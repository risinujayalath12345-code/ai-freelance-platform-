-- =====================================================================
-- File 02: Functions (UDFs), Triggers, Views, Stored Procedures
-- Run AFTER 01_schema.sql and BEFORE 03_sample_data.sql
-- (the sample data deliberately goes through the triggers)
-- =====================================================================
USE ai_freelance_platform;

DELIMITER $$

-- =====================================================================
-- USER DEFINED FUNCTIONS
-- =====================================================================

-- UDF 1: platform service fee on a payment amount (tiered)
--   up to 1,000 -> 10% | up to 3,000 -> 8% | above 3,000 -> 5%
CREATE FUNCTION fn_platform_fee(p_amount DECIMAL(10,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RETURN 0;
    ELSEIF p_amount <= 1000 THEN
        RETURN ROUND(p_amount * 0.10, 2);
    ELSEIF p_amount <= 3000 THEN
        RETURN ROUND(p_amount * 0.08, 2);
    ELSE
        RETURN ROUND(p_amount * 0.05, 2);
    END IF;
END$$

-- UDF 2: average rating a freelancer received from clients (NULL if unrated)
CREATE FUNCTION fn_freelancer_avg_rating(p_freelancer_id INT)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(3,2);
    SELECT ROUND(AVG(r.rating), 2) INTO v_avg
    FROM review r
    JOIN assignment a ON a.assignment_id = r.assignment_id
    WHERE a.freelancer_id = p_freelancer_id
      AND r.reviewer_type = 'Client';
    RETURN v_avg;
END$$

-- UDF 3: average rating a client received from freelancers (NULL if unrated)
CREATE FUNCTION fn_client_avg_rating(p_client_id INT)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(3,2);
    SELECT ROUND(AVG(r.rating), 2) INTO v_avg
    FROM review r
    JOIN assignment a ON a.assignment_id = r.assignment_id
    JOIN project p    ON p.project_id    = a.project_id
    WHERE p.client_id = p_client_id
      AND r.reviewer_type = 'Freelancer';
    RETURN v_avg;
END$$

-- UDF 4: freelancer net earnings = completed payments minus platform fees
CREATE FUNCTION fn_freelancer_net_earnings(p_freelancer_id INT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_net DECIMAL(12,2);
    SELECT COALESCE(SUM(pay.amount - fn_platform_fee(pay.amount)), 0) INTO v_net
    FROM payment pay
    JOIN assignment a ON a.assignment_id = pay.assignment_id
    WHERE a.freelancer_id = p_freelancer_id
      AND pay.status = 'Completed';
    RETURN v_net;
END$$

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- ---- ASSIGNMENT ------------------------------------------------------

-- Trigger 1a: validate before a freelancer is assigned
CREATE TRIGGER trg_assignment_before_insert
BEFORE INSERT ON assignment
FOR EACH ROW
BEGIN
    DECLARE v_proj_status  VARCHAR(20);
    DECLARE v_prop_project INT;
    DECLARE v_prop_free    INT;
    DECLARE v_prop_status  VARCHAR(20);

    SELECT status INTO v_proj_status FROM project WHERE project_id = NEW.project_id;
    IF v_proj_status IS NULL OR v_proj_status <> 'Open' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only an Open project can be assigned to a freelancer.';
    END IF;

    SELECT project_id, freelancer_id, status
      INTO v_prop_project, v_prop_free, v_prop_status
      FROM proposal WHERE proposal_id = NEW.proposal_id;

    IF v_prop_project IS NULL OR v_prop_project <> NEW.project_id
       OR v_prop_free <> NEW.freelancer_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Proposal does not match the given project and freelancer.';
    END IF;
    IF v_prop_status <> 'Pending' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only a Pending proposal can be accepted.';
    END IF;
END$$

-- Trigger 1b: AUTOMATICALLY update project status when a freelancer is assigned
--   project -> In Progress, chosen proposal -> Accepted, rival proposals -> Rejected
CREATE TRIGGER trg_assignment_after_insert
AFTER INSERT ON assignment
FOR EACH ROW
BEGIN
    UPDATE project  SET status = 'In Progress' WHERE project_id  = NEW.project_id;
    UPDATE proposal SET status = 'Accepted'    WHERE proposal_id = NEW.proposal_id;
    UPDATE proposal SET status = 'Rejected'
     WHERE project_id = NEW.project_id
       AND proposal_id <> NEW.proposal_id
       AND status = 'Pending';
END$$

-- Trigger 2a: default the end date when an assignment is completed
CREATE TRIGGER trg_assignment_before_update
BEFORE UPDATE ON assignment
FOR EACH ROW
BEGIN
    IF NEW.status = 'Completed' AND NEW.end_date IS NULL THEN
        SET NEW.end_date = CURRENT_DATE;
    END IF;
END$$

-- Trigger 2b: keep project status in step with the assignment status
CREATE TRIGGER trg_assignment_after_update
AFTER UPDATE ON assignment
FOR EACH ROW
BEGIN
    IF OLD.status <> 'Completed' AND NEW.status = 'Completed' THEN
        UPDATE project SET status = 'Completed' WHERE project_id = NEW.project_id;
    ELSEIF OLD.status <> 'Terminated' AND NEW.status = 'Terminated' THEN
        UPDATE project SET status = 'Cancelled' WHERE project_id = NEW.project_id;
    END IF;
END$$

-- ---- PAYMENT ---------------------------------------------------------

-- Trigger 3a: block payments that would exceed the agreed amount
CREATE TRIGGER trg_payment_before_insert
BEFORE INSERT ON payment
FOR EACH ROW
BEGIN
    DECLARE v_agreed DECIMAL(10,2);
    DECLARE v_status VARCHAR(20);
    DECLARE v_paid   DECIMAL(10,2);

    SELECT agreed_amount, status INTO v_agreed, v_status
      FROM assignment WHERE assignment_id = NEW.assignment_id;

    IF v_status = 'Terminated' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot record a payment for a terminated assignment.';
    END IF;

    IF NEW.status = 'Completed' THEN
        SELECT COALESCE(SUM(amount), 0) INTO v_paid
          FROM payment
         WHERE assignment_id = NEW.assignment_id AND status = 'Completed';
        IF v_paid + NEW.amount > v_agreed THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Payment exceeds the outstanding amount of the assignment.';
        END IF;
    END IF;
END$$

-- Trigger 3b: AUTOMATICALLY update paid / outstanding amount when a payment is recorded
CREATE TRIGGER trg_payment_after_insert
AFTER INSERT ON payment
FOR EACH ROW
BEGIN
    UPDATE assignment
       SET paid_amount = (SELECT COALESCE(SUM(amount), 0) FROM payment
                           WHERE assignment_id = NEW.assignment_id AND status = 'Completed')
     WHERE assignment_id = NEW.assignment_id;
END$$

-- Trigger 3c: also recalculate when a payment's status/amount changes
--             (e.g. Pending -> Completed, Completed -> Refunded)
CREATE TRIGGER trg_payment_after_update
AFTER UPDATE ON payment
FOR EACH ROW
BEGIN
    UPDATE assignment
       SET paid_amount = (SELECT COALESCE(SUM(amount), 0) FROM payment
                           WHERE assignment_id = NEW.assignment_id AND status = 'Completed')
     WHERE assignment_id = NEW.assignment_id;
END$$

-- ---- REVIEW ----------------------------------------------------------

-- Trigger 4: reviews are only allowed once the assignment is completed
CREATE TRIGGER trg_review_before_insert
BEFORE INSERT ON review
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT status INTO v_status FROM assignment WHERE assignment_id = NEW.assignment_id;
    IF v_status IS NULL OR v_status <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Reviews can only be submitted for completed assignments.';
    END IF;
END$$

DELIMITER ;

-- =====================================================================
-- VIEWS
-- =====================================================================

-- View 1: freelancer project summary
CREATE OR REPLACE VIEW vw_freelancer_project_summary AS
SELECT  f.freelancer_id,
        CONCAT(f.first_name, ' ', f.last_name)                    AS freelancer_name,
        f.country,
        COUNT(a.assignment_id)                                    AS total_assignments,
        COALESCE(SUM(a.status = 'Completed'), 0)                  AS completed_projects,
        COALESCE(SUM(a.status = 'Active'), 0)                     AS active_projects,
        COALESCE(SUM(a.paid_amount), 0)                           AS gross_earnings,
        fn_freelancer_net_earnings(f.freelancer_id)               AS net_earnings,
        fn_freelancer_avg_rating(f.freelancer_id)                 AS avg_client_rating
FROM freelancer f
LEFT JOIN assignment a ON a.freelancer_id = f.freelancer_id
GROUP BY f.freelancer_id, f.first_name, f.last_name, f.country;

-- View 2: client project summary
CREATE OR REPLACE VIEW vw_client_project_summary AS
SELECT  c.client_id,
        c.organization_name,
        c.country,
        COUNT(p.project_id)                                       AS projects_posted,
        COALESCE(SUM(p.status = 'Open'), 0)                       AS open_projects,
        COALESCE(SUM(p.status = 'In Progress'), 0)                AS in_progress_projects,
        COALESCE(SUM(p.status = 'Completed'), 0)                  AS completed_projects,
        COALESCE(SUM(p.budget), 0)                                AS total_budget,
        (SELECT COALESCE(SUM(a.paid_amount), 0)
           FROM assignment a JOIN project p2 ON p2.project_id = a.project_id
          WHERE p2.client_id = c.client_id)                       AS total_paid,
        fn_client_avg_rating(c.client_id)                         AS avg_freelancer_rating
FROM client c
LEFT JOIN project p ON p.client_id = c.client_id
GROUP BY c.client_id, c.organization_name, c.country;

-- View 3: project payment summary
CREATE OR REPLACE VIEW vw_project_payment_summary AS
SELECT  p.project_id,
        p.title,
        c.organization_name                          AS client,
        CONCAT(f.first_name, ' ', f.last_name)       AS freelancer,
        p.status                                     AS project_status,
        a.agreed_amount,
        a.paid_amount,
        a.outstanding_amount,
        CASE WHEN a.paid_amount = 0                    THEN 'Not Paid'
             WHEN a.paid_amount < a.agreed_amount      THEN 'Partially Paid'
             ELSE 'Fully Paid' END                   AS payment_status
FROM assignment a
JOIN project    p ON p.project_id    = a.project_id
JOIN client     c ON c.client_id     = p.client_id
JOIN freelancer f ON f.freelancer_id = a.freelancer_id;

-- View 4: AI service / project report
CREATE OR REPLACE VIEW vw_ai_service_report AS
SELECT  s.service_id,
        s.service_name,
        cat.category_name,
        s.base_price,
        COUNT(DISTINCT p.project_id)                 AS projects_requested,
        ROUND(AVG(p.budget), 2)                      AS avg_project_budget,
        (SELECT COUNT(*) FROM freelancer_service fs
          WHERE fs.service_id = s.service_id)        AS freelancers_offering
FROM ai_service s
JOIN ai_category cat ON cat.category_id = s.category_id
LEFT JOIN project p  ON p.service_id    = s.service_id
GROUP BY s.service_id, s.service_name, cat.category_name, s.base_price;

-- View 5: monthly platform revenue (fees on completed payments)
CREATE OR REPLACE VIEW vw_monthly_revenue AS
SELECT  DATE_FORMAT(pay.payment_date, '%Y-%m')       AS revenue_month,
        COUNT(*)                                     AS payments_count,
        SUM(pay.amount)                              AS total_paid,
        SUM(fn_platform_fee(pay.amount))             AS platform_fees
FROM payment pay
WHERE pay.status = 'Completed'
GROUP BY DATE_FORMAT(pay.payment_date, '%Y-%m');

-- View 6: open projects with their required skills (what freelancers browse)
CREATE OR REPLACE VIEW vw_open_projects AS
SELECT  p.project_id,
        p.title,
        c.organization_name                          AS client,
        p.budget,
        p.deadline,
        GROUP_CONCAT(CONCAT(s.skill_name, ' (', pr.required_level, ')')
                     ORDER BY s.skill_name SEPARATOR ', ') AS required_skills
FROM project p
JOIN client c ON c.client_id = p.client_id
LEFT JOIN project_requirement pr ON pr.project_id = p.project_id
LEFT JOIN ai_skill s ON s.skill_id = pr.skill_id
WHERE p.status = 'Open'
GROUP BY p.project_id, p.title, c.organization_name, p.budget, p.deadline;

-- =====================================================================
-- STORED PROCEDURES
-- =====================================================================
DELIMITER $$

-- SP 1: create / register a project (with validation)
CREATE PROCEDURE sp_create_project(
    IN  p_client_id  INT,
    IN  p_service_id INT,
    IN  p_title      VARCHAR(150),
    IN  p_description TEXT,
    IN  p_budget     DECIMAL(10,2),
    IN  p_deadline   DATE,
    OUT p_project_id INT)
BEGIN
    DECLARE v_client_status VARCHAR(20);

    SELECT account_status INTO v_client_status FROM client WHERE client_id = p_client_id;
    IF v_client_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Client does not exist.';
    ELSEIF v_client_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Client account is not active.';
    ELSEIF p_budget IS NULL OR p_budget <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Budget must be greater than zero.';
    ELSEIF p_deadline IS NULL OR p_deadline <= CURRENT_DATE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Deadline must be a future date.';
    END IF;

    INSERT INTO project (client_id, service_id, title, description, budget, posted_date, deadline)
    VALUES (p_client_id, p_service_id, p_title, p_description, p_budget, CURRENT_DATE, p_deadline);

    SET p_project_id = LAST_INSERT_ID();
END$$

-- SP 2: add / update a skill requirement of an open project
CREATE PROCEDURE sp_add_project_requirement(
    IN p_project_id INT,
    IN p_skill_id   INT,
    IN p_level      VARCHAR(20))
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT status INTO v_status FROM project WHERE project_id = p_project_id;
    IF v_status IS NULL OR v_status <> 'Open' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Requirements can only be changed on an Open project.';
    END IF;
    INSERT INTO project_requirement (project_id, skill_id, required_level)
    VALUES (p_project_id, p_skill_id, p_level)
    ON DUPLICATE KEY UPDATE required_level = VALUES(required_level);
END$$

-- SP 3: freelancer submits a proposal (with validation)
CREATE PROCEDURE sp_submit_proposal(
    IN  p_project_id    INT,
    IN  p_freelancer_id INT,
    IN  p_bid           DECIMAL(10,2),
    IN  p_days          INT,
    IN  p_cover_letter  TEXT,
    OUT p_proposal_id   INT)
BEGIN
    DECLARE v_proj_status VARCHAR(20);
    DECLARE v_free_status VARCHAR(20);

    SELECT status INTO v_proj_status FROM project WHERE project_id = p_project_id;
    SELECT account_status INTO v_free_status FROM freelancer WHERE freelancer_id = p_freelancer_id;

    IF v_proj_status IS NULL OR v_proj_status <> 'Open' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project is not open for proposals.';
    ELSEIF v_free_status IS NULL OR v_free_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Freelancer account is not active.';
    ELSEIF EXISTS (SELECT 1 FROM proposal
                    WHERE project_id = p_project_id AND freelancer_id = p_freelancer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Freelancer has already submitted a proposal.';
    END IF;

    INSERT INTO proposal (project_id, freelancer_id, bid_amount, delivery_days,
                          cover_letter, submitted_date)
    VALUES (p_project_id, p_freelancer_id, p_bid, p_days, p_cover_letter, CURRENT_DATE);

    SET p_proposal_id = LAST_INSERT_ID();
END$$

-- SP 4: client selects a freelancer - turns a proposal into an assignment.
--       Triggers then update project and proposal statuses.
CREATE PROCEDURE sp_award_project(
    IN  p_proposal_id   INT,
    IN  p_start_date    DATE,
    OUT p_assignment_id INT)
BEGIN
    DECLARE v_project INT;
    DECLARE v_free    INT;
    DECLARE v_bid     DECIMAL(10,2);

    SELECT project_id, freelancer_id, bid_amount
      INTO v_project, v_free, v_bid
      FROM proposal WHERE proposal_id = p_proposal_id;

    IF v_project IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Proposal does not exist.';
    END IF;

    INSERT INTO assignment (project_id, freelancer_id, proposal_id, agreed_amount, start_date)
    VALUES (v_project, v_free, p_proposal_id, v_bid, p_start_date);

    SET p_assignment_id = LAST_INSERT_ID();
END$$

-- SP 5: retrieve freelancers by skill name and minimum proficiency
CREATE PROCEDURE sp_find_freelancers_by_skill(
    IN p_skill_name VARCHAR(80),
    IN p_min_level  VARCHAR(20))
BEGIN
    SELECT  f.freelancer_id,
            CONCAT(f.first_name, ' ', f.last_name)  AS freelancer_name,
            f.country,
            f.hourly_rate,
            fs.proficiency_level,
            fs.years_experience,
            fn_freelancer_avg_rating(f.freelancer_id) AS avg_rating
    FROM freelancer_skill fs
    JOIN freelancer f ON f.freelancer_id = fs.freelancer_id
    JOIN ai_skill   s ON s.skill_id      = fs.skill_id
    WHERE s.skill_name = p_skill_name
      AND f.account_status = 'Active'
      AND fs.proficiency_level + 0 >= FIELD(p_min_level,'Beginner','Intermediate','Advanced','Expert')
    ORDER BY fs.proficiency_level + 0 DESC, fs.years_experience DESC;
END$$

-- SP 6: freelancers who satisfy ALL skill requirements of a project
CREATE PROCEDURE sp_match_freelancers_to_project(IN p_project_id INT)
BEGIN
    SELECT  f.freelancer_id,
            CONCAT(f.first_name, ' ', f.last_name) AS freelancer_name,
            f.hourly_rate,
            fn_freelancer_avg_rating(f.freelancer_id) AS avg_rating
    FROM freelancer f
    JOIN freelancer_skill fs ON fs.freelancer_id = f.freelancer_id
    JOIN project_requirement pr ON pr.skill_id = fs.skill_id
                               AND pr.project_id = p_project_id
                               AND fs.proficiency_level + 0 >= pr.required_level + 0
    WHERE f.account_status = 'Active'
    GROUP BY f.freelancer_id, f.first_name, f.last_name, f.hourly_rate
    HAVING COUNT(*) = (SELECT COUNT(*) FROM project_requirement WHERE project_id = p_project_id)
    ORDER BY avg_rating DESC;
END$$

-- SP 7: freelancer report (profile + skills + assignment history)
CREATE PROCEDURE sp_freelancer_report(IN p_freelancer_id INT)
BEGIN
    SELECT * FROM vw_freelancer_project_summary WHERE freelancer_id = p_freelancer_id;

    SELECT s.skill_name, fs.proficiency_level, fs.years_experience
      FROM freelancer_skill fs JOIN ai_skill s ON s.skill_id = fs.skill_id
     WHERE fs.freelancer_id = p_freelancer_id
     ORDER BY fs.proficiency_level + 0 DESC;

    SELECT p.title, c.organization_name AS client, a.status,
           a.agreed_amount, a.paid_amount, a.start_date, a.end_date
      FROM assignment a
      JOIN project p ON p.project_id = a.project_id
      JOIN client  c ON c.client_id  = p.client_id
     WHERE a.freelancer_id = p_freelancer_id
     ORDER BY a.start_date;
END$$

-- SP 8: payment / revenue report for a date range
CREATE PROCEDURE sp_revenue_report(IN p_from DATE, IN p_to DATE)
BEGIN
    IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid date range.';
    END IF;

    -- by month
    SELECT DATE_FORMAT(payment_date, '%Y-%m') AS revenue_month,
           COUNT(*)                           AS payments_count,
           SUM(amount)                        AS total_paid,
           SUM(fn_platform_fee(amount))       AS platform_fees
      FROM payment
     WHERE status = 'Completed' AND payment_date BETWEEN p_from AND p_to
     GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
     ORDER BY revenue_month;

    -- grand totals incl. pending / failed amounts
    SELECT SUM(CASE WHEN status = 'Completed' THEN amount END)               AS completed_total,
           SUM(CASE WHEN status = 'Completed' THEN fn_platform_fee(amount) END) AS platform_fees,
           SUM(CASE WHEN status = 'Pending'   THEN amount END)               AS pending_total,
           SUM(CASE WHEN status = 'Failed'    THEN amount END)               AS failed_total
      FROM payment
     WHERE payment_date BETWEEN p_from AND p_to;
END$$

DELIMITER ;
