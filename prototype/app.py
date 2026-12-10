"""
AI Projects & Services Freelancing Platform - prototype web application
PUSL2019 C1

A thin Flask front end over the MySQL database in sql/01..04.
All business rules stay in the database: the app calls the stored
procedures, reads the views and lets the triggers do their work.
Any error raised by a trigger / procedure / CHECK constraint is shown
to the user as a flash message.

Run:  pip install -r requirements.txt
      python app.py          ->  http://127.0.0.1:5000
"""
import os
from datetime import date

import pymysql
import pymysql.cursors
from flask import Flask, flash, g, redirect, render_template, request, url_for

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "dev-only-secret")

DB_CONFIG = dict(
    host=os.environ.get("DB_HOST", "127.0.0.1"),
    port=int(os.environ.get("DB_PORT", "3306")),
    user=os.environ.get("DB_USER", "root"),
    password=os.environ.get("DB_PASSWORD", ""),
    database=os.environ.get("DB_NAME", "ai_freelance_platform"),
    charset="utf8mb4",
    cursorclass=pymysql.cursors.DictCursor,
    autocommit=True,
)

LEVELS = ["Beginner", "Intermediate", "Advanced", "Expert"]
METHODS = ["Bank Transfer", "Credit Card", "PayPal", "Payoneer"]
PAY_STATUSES = ["Pending", "Completed", "Failed", "Refunded"]


# ---------------------------------------------------------------- DB helpers
def conn():
    if "db" not in g:
        g.db = pymysql.connect(**DB_CONFIG)
    return g.db


@app.teardown_appcontext
def close_db(_exc):
    db = g.pop("db", None)
    if db is not None:
        db.close()


def q(sql, args=None, one=False):
    """Run a SELECT and return list of dicts (or a single dict)."""
    with conn().cursor() as cur:
        cur.execute(sql, args or ())
        rows = cur.fetchall()
    if one:
        return rows[0] if rows else None
    return rows


def ex(sql, args=None):
    """Run INSERT / UPDATE / DELETE (autocommit)."""
    with conn().cursor() as cur:
        cur.execute(sql, args or ())
        return cur.lastrowid


def call(proc, args=()):
    """CALL a procedure that returns result sets; returns a list of them."""
    sets = []
    with conn().cursor() as cur:
        cur.callproc(proc, args)
        sets.append(cur.fetchall())
        while cur.nextset():
            sets.append(cur.fetchall())
    return sets


def call_out(proc, args):
    """CALL a procedure whose LAST parameter is an OUT id; returns that id."""
    placeholders = ",".join(["%s"] * len(args))
    with conn().cursor() as cur:
        cur.execute(f"CALL {proc}({placeholders}, @out_id)", args)
        while cur.nextset():
            pass
        cur.execute("SELECT @out_id AS id")
        return cur.fetchone()["id"]


def attempt(fn, ok_message):
    """Run fn(); flash success, or the database's own error message."""
    try:
        result = fn()
        flash(ok_message, "ok")
        return result
    except pymysql.MySQLError as e:
        flash(e.args[1] if len(e.args) > 1 else str(e), "err")
        return None


@app.template_filter("money")
def money(v):
    return "-" if v is None else f"{float(v):,.2f}"


@app.template_filter("css")
def css_class(v):
    return str(v).lower().replace(" ", "-")


@app.context_processor
def inject_globals():
    return dict(LEVELS=LEVELS, METHODS=METHODS, PAY_STATUSES=PAY_STATUSES,
                today=date.today().isoformat())


@app.errorhandler(pymysql.err.OperationalError)
def db_unreachable(e):
    return render_template("error.html", error=str(e)), 500


# ----------------------------------------------------------------- Dashboard
@app.route("/")
def dashboard():
    stats = q("""
        SELECT (SELECT COUNT(*) FROM project WHERE status='Open')        AS open_projects,
               (SELECT COUNT(*) FROM project WHERE status='In Progress') AS in_progress,
               (SELECT COUNT(*) FROM project WHERE status='Completed')   AS completed,
               (SELECT COUNT(*) FROM freelancer WHERE account_status='Active') AS freelancers,
               (SELECT COUNT(*) FROM client WHERE account_status='Active')     AS clients,
               (SELECT COALESCE(SUM(amount),0) FROM payment WHERE status='Completed') AS total_paid,
               (SELECT COUNT(*) FROM complaint WHERE status IN ('Open','Under Review')) AS open_complaints
    """, one=True)
    revenue = q("SELECT * FROM vw_monthly_revenue ORDER BY revenue_month")
    top = q("""SELECT * FROM vw_freelancer_project_summary
               ORDER BY gross_earnings DESC LIMIT 5""")
    return render_template("dashboard.html", stats=stats, revenue=revenue, top=top)


# ------------------------------------------------------------------ Projects
@app.route("/projects")
def projects():
    status = request.args.get("status", "")
    sql = """SELECT p.project_id, p.title, p.budget, p.deadline, p.status,
                    c.organization_name AS client, s.service_name,
                    (SELECT COUNT(*) FROM proposal pr WHERE pr.project_id = p.project_id) AS proposals
             FROM project p
             JOIN client c ON c.client_id = p.client_id
             LEFT JOIN ai_service s ON s.service_id = p.service_id"""
    args = ()
    if status:
        sql += " WHERE p.status = %s"
        args = (status,)
    sql += " ORDER BY p.project_id DESC"
    return render_template("projects.html", rows=q(sql, args), status=status)


@app.route("/projects/new", methods=["GET", "POST"])
def project_new():
    if request.method == "POST":
        f = request.form

        def create():
            pid = call_out("sp_create_project", (
                f["client_id"], f.get("service_id") or None, f["title"],
                f["description"], f["budget"], f["deadline"]))
            for s in q("SELECT skill_id FROM ai_skill"):
                level = f.get(f"level_{s['skill_id']}")
                if level:
                    call("sp_add_project_requirement", (pid, s["skill_id"], level))
            return pid

        pid = attempt(create, "Project posted (status: Open).")
        if pid:
            return redirect(url_for("project_detail", pid=pid))
    return render_template(
        "project_new.html",
        clients=q("SELECT client_id, organization_name FROM client WHERE account_status='Active' ORDER BY 2"),
        services=q("SELECT service_id, service_name FROM ai_service ORDER BY 2"),
        skills=q("SELECT skill_id, skill_name FROM ai_skill ORDER BY 2"),
        form=request.form)


@app.route("/projects/<int:pid>")
def project_detail(pid):
    project = q("""SELECT p.*, c.organization_name AS client, s.service_name
                   FROM project p JOIN client c ON c.client_id = p.client_id
                   LEFT JOIN ai_service s ON s.service_id = p.service_id
                   WHERE p.project_id = %s""", (pid,), one=True)
    if not project:
        return render_template("error.html", error="Project not found."), 404
    reqs = q("""SELECT s.skill_name, pr.required_level FROM project_requirement pr
                JOIN ai_skill s ON s.skill_id = pr.skill_id
                WHERE pr.project_id = %s ORDER BY s.skill_name""", (pid,))
    proposals = q("""SELECT pr.*, CONCAT(f.first_name,' ',f.last_name) AS freelancer,
                            fn_freelancer_avg_rating(f.freelancer_id) AS rating
                     FROM proposal pr JOIN freelancer f ON f.freelancer_id = pr.freelancer_id
                     WHERE pr.project_id = %s ORDER BY pr.bid_amount""", (pid,))
    assignment = q("SELECT assignment_id FROM assignment WHERE project_id = %s", (pid,), one=True)
    matches = []
    if reqs and project["status"] == "Open":
        matches = call("sp_match_freelancers_to_project", (pid,))[0]
    freelancers = q("SELECT freelancer_id, CONCAT(first_name,' ',last_name) AS name FROM freelancer WHERE account_status='Active' ORDER BY 2")
    return render_template("project_detail.html", p=project, reqs=reqs, proposals=proposals,
                           assignment=assignment, matches=matches, freelancers=freelancers)


@app.route("/projects/<int:pid>/proposal", methods=["POST"])
def proposal_submit(pid):
    f = request.form
    attempt(lambda: call_out("sp_submit_proposal", (
        pid, f["freelancer_id"], f["bid"], f["days"], f.get("cover_letter", ""))),
        "Proposal submitted (status: Pending).")
    return redirect(url_for("project_detail", pid=pid))


@app.route("/proposals/<int:prop_id>/award", methods=["POST"])
def proposal_award(prop_id):
    row = q("SELECT project_id FROM proposal WHERE proposal_id = %s", (prop_id,), one=True)
    aid = attempt(lambda: call_out("sp_award_project", (
        prop_id, request.form.get("start_date") or date.today().isoformat())),
        "Freelancer assigned. Triggers set project -> In Progress, proposal -> Accepted, rivals -> Rejected.")
    if aid:
        return redirect(url_for("assignment_detail", aid=aid))
    return redirect(url_for("project_detail", pid=row["project_id"]) if row else url_for("projects"))


# --------------------------------------------------------------- Assignments
@app.route("/assignments")
def assignments():
    rows = q("""SELECT a.assignment_id, v.* FROM vw_project_payment_summary v
                JOIN assignment a ON a.project_id = v.project_id
                ORDER BY a.assignment_id DESC""")
    return render_template("assignments.html", rows=rows)


@app.route("/assignments/<int:aid>")
def assignment_detail(aid):
    a = q("""SELECT a.*, p.title, p.project_id, c.organization_name AS client,
                    CONCAT(f.first_name,' ',f.last_name) AS freelancer
             FROM assignment a JOIN project p ON p.project_id = a.project_id
             JOIN client c ON c.client_id = p.client_id
             JOIN freelancer f ON f.freelancer_id = a.freelancer_id
             WHERE a.assignment_id = %s""", (aid,), one=True)
    if not a:
        return render_template("error.html", error="Assignment not found."), 404
    return render_template(
        "assignment_detail.html", a=a,
        payments=q("SELECT *, fn_platform_fee(amount) AS fee FROM payment WHERE assignment_id=%s ORDER BY payment_date, payment_id", (aid,)),
        reviews=q("SELECT * FROM review WHERE assignment_id=%s", (aid,)),
        complaints=q("SELECT * FROM complaint WHERE assignment_id=%s", (aid,)))


@app.route("/assignments/<int:aid>/payment", methods=["POST"])
def payment_add(aid):
    f = request.form
    attempt(lambda: ex("""INSERT INTO payment (assignment_id, amount, payment_date, method, status, reference_no)
                          VALUES (%s,%s,%s,%s,%s,%s)""",
                       (aid, f["amount"], f["payment_date"], f["method"], f["status"],
                        f.get("reference_no") or None)),
            "Payment recorded. Trigger recalculated paid / outstanding amounts.")
    return redirect(url_for("assignment_detail", aid=aid))


@app.route("/payments/<int:pay_id>/status", methods=["POST"])
def payment_status(pay_id):
    row = q("SELECT assignment_id FROM payment WHERE payment_id=%s", (pay_id,), one=True)
    attempt(lambda: ex("UPDATE payment SET status=%s WHERE payment_id=%s",
                       (request.form["status"], pay_id)),
            "Payment status updated. Trigger recalculated paid amount.")
    return redirect(url_for("assignment_detail", aid=row["assignment_id"]))


@app.route("/assignments/<int:aid>/status", methods=["POST"])
def assignment_status(aid):
    new = request.form["status"]
    attempt(lambda: ex("UPDATE assignment SET status=%s WHERE assignment_id=%s", (new, aid)),
            f"Assignment marked {new}. Trigger updated the project status.")
    return redirect(url_for("assignment_detail", aid=aid))


@app.route("/assignments/<int:aid>/review", methods=["POST"])
def review_add(aid):
    f = request.form
    attempt(lambda: ex("""INSERT INTO review (assignment_id, reviewer_type, rating, comment)
                          VALUES (%s,%s,%s,%s)""",
                       (aid, f["reviewer_type"], f["rating"], f.get("comment") or None)),
            "Review saved.")
    return redirect(url_for("assignment_detail", aid=aid))


@app.route("/assignments/<int:aid>/complaint", methods=["POST"])
def complaint_add(aid):
    f = request.form
    attempt(lambda: ex("""INSERT INTO complaint (assignment_id, raised_by, subject, details)
                          VALUES (%s,%s,%s,%s)""",
                       (aid, f["raised_by"], f["subject"], f.get("details") or None)),
            "Complaint logged (status: Open).")
    return redirect(url_for("assignment_detail", aid=aid))


# ----------------------------------------------------- Freelancers / Clients
@app.route("/freelancers")
def freelancers():
    skill, level = request.args.get("skill", ""), request.args.get("level", "Beginner")
    found = None
    if skill:
        found = call("sp_find_freelancers_by_skill", (skill, level))[0]
    return render_template(
        "freelancers.html",
        rows=q("SELECT * FROM vw_freelancer_project_summary ORDER BY freelancer_id"),
        skills=q("SELECT skill_name FROM ai_skill ORDER BY 1"),
        found=found, skill=skill, level=level)


@app.route("/freelancers/<int:fid>")
def freelancer_detail(fid):
    sets = call("sp_freelancer_report", (fid,))
    if not sets[0]:
        return render_template("error.html", error="Freelancer not found."), 404
    profile = q("SELECT * FROM freelancer WHERE freelancer_id=%s", (fid,), one=True)
    return render_template("freelancer_detail.html", profile=profile,
                           summary=sets[0][0], skills=sets[1], history=sets[2])


@app.route("/clients")
def clients():
    return render_template("clients.html",
                           rows=q("SELECT * FROM vw_client_project_summary ORDER BY client_id"))


# ------------------------------------------------------------------- Reports
@app.route("/services")
def services():
    return render_template("services.html",
                           rows=q("SELECT * FROM vw_ai_service_report ORDER BY projects_requested DESC, service_id"))


@app.route("/reports")
def reports():
    d_from = request.args.get("from", "2026-01-01")
    d_to = request.args.get("to", "2026-12-31")
    monthly, totals = [], None
    try:
        sets = call("sp_revenue_report", (d_from, d_to))
        monthly, totals = sets[0], (sets[1][0] if len(sets) > 1 and sets[1] else None)
    except pymysql.MySQLError as e:
        flash(e.args[1] if len(e.args) > 1 else str(e), "err")
    return render_template("reports.html", monthly=monthly, totals=totals,
                           d_from=d_from, d_to=d_to)


if __name__ == "__main__":
    app.run(debug=True)
