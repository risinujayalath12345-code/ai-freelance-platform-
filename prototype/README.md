# Prototype web application

A small Flask front end for the AI Projects & Services Freelancing Platform database (PUSL2019 C1).
It contains no business logic of its own: every rule is enforced by the database, and the app only calls
the stored procedures, reads the views and shows any trigger / CHECK error as a red message.

## Setup
1. Load the database (see the main README run order, or `sql/freelancing_platform_full.sql`).
2. Install and run:

       pip install -r requirements.txt
       export DB_USER=root DB_PASSWORD=yourpassword      # DB_HOST, DB_PORT, DB_NAME also supported
       python app.py                                     # http://127.0.0.1:5000

On Windows PowerShell use `$env:DB_PASSWORD="yourpassword"` instead of `export`.

## Screens and what they demonstrate
| Screen | Database objects used |
|---|---|
| Dashboard | `vw_monthly_revenue`, `vw_freelancer_project_summary`, aggregate counts |
| Projects / Post project | `sp_create_project`, `sp_add_project_requirement` |
| Project detail | `sp_submit_proposal`, `sp_award_project` (triggers set statuses), `sp_match_freelancers_to_project` |
| Assignments | `vw_project_payment_summary`; payment trigger updates paid / outstanding; completion trigger updates the project |
| Assignment detail | payments (overpayment blocked), reviews (only after completion), complaints, `fn_platform_fee` |
| Freelancers | `sp_find_freelancers_by_skill`, `sp_freelancer_report`, `fn_freelancer_avg_rating`, `fn_freelancer_net_earnings` |
| Clients / Services | `vw_client_project_summary`, `vw_ai_service_report` |
| Revenue | `sp_revenue_report` |

## Suggested demo flow
1. **Post project** for Ceylon Health Analytics with a few required skills.
2. Open the project: see matching freelancers, submit two proposals from different freelancers.
3. **Award** one: project becomes *In Progress*, the winner *Accepted*, the other *Rejected* (trigger).
4. On the assignment, record a payment, then try one larger than the outstanding amount to see the error.
5. Try adding a review before completion (error), then **Mark completed** and add the review.

The app has no login: it is a single-user demo, and the "freelancer" and "client" are chosen from drop-downs.
