-- =====================================================================
-- PUSL2019 Coursework C1 - AI Projects and Services Freelancing Platform
-- File 01: Schema (DDL) - tables, constraints, indexes
-- Target: MySQL 8 / MariaDB 10.5+   (run with --default-character-set=utf8mb4)
-- =====================================================================

DROP DATABASE IF EXISTS ai_freelance_platform;
CREATE DATABASE ai_freelance_platform
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ai_freelance_platform;

-- ---------------------------------------------------------------------
-- 1. AI_CATEGORY : categories of AI work (managed by administrators)
-- ---------------------------------------------------------------------
CREATE TABLE ai_category (
    category_id    INT           NOT NULL AUTO_INCREMENT,
    category_name  VARCHAR(60)   NOT NULL,
    description    VARCHAR(255),
    CONSTRAINT pk_ai_category PRIMARY KEY (category_id),
    CONSTRAINT uq_ai_category_name UNIQUE (category_name)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. AI_SKILL : individual technical skills (e.g. PyTorch, spaCy)
-- ---------------------------------------------------------------------
CREATE TABLE ai_skill (
    skill_id     INT          NOT NULL AUTO_INCREMENT,
    skill_name   VARCHAR(80)  NOT NULL,
    category_id  INT          NOT NULL,
    CONSTRAINT pk_ai_skill PRIMARY KEY (skill_id),
    CONSTRAINT uq_ai_skill_name UNIQUE (skill_name),
    CONSTRAINT fk_skill_category FOREIGN KEY (category_id)
        REFERENCES ai_category (category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. AI_SERVICE : services that freelancers can offer / clients can request
-- ---------------------------------------------------------------------
CREATE TABLE ai_service (
    service_id    INT            NOT NULL AUTO_INCREMENT,
    service_name  VARCHAR(100)   NOT NULL,
    description   VARCHAR(255),
    category_id   INT            NOT NULL,
    base_price    DECIMAL(10,2)  NOT NULL,
    CONSTRAINT pk_ai_service PRIMARY KEY (service_id),
    CONSTRAINT uq_ai_service_name UNIQUE (service_name),
    CONSTRAINT chk_service_price CHECK (base_price > 0),
    CONSTRAINT fk_service_category FOREIGN KEY (category_id)
        REFERENCES ai_category (category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. FREELANCER
-- ---------------------------------------------------------------------
CREATE TABLE freelancer (
    freelancer_id    INT           NOT NULL AUTO_INCREMENT,
    first_name       VARCHAR(50)   NOT NULL,
    last_name        VARCHAR(50)   NOT NULL,
    email            VARCHAR(100)  NOT NULL,
    phone            VARCHAR(20),
    country          VARCHAR(50)   NOT NULL,
    hourly_rate      DECIMAL(8,2)  NOT NULL,
    bio              TEXT,
    registered_date  DATE          NOT NULL DEFAULT (CURRENT_DATE),
    account_status   ENUM('Active','Suspended','Deactivated') NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_freelancer PRIMARY KEY (freelancer_id),
    CONSTRAINT uq_freelancer_email UNIQUE (email),
    CONSTRAINT chk_freelancer_rate CHECK (hourly_rate > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. CLIENT (client / organisation)
-- ---------------------------------------------------------------------
CREATE TABLE client (
    client_id          INT           NOT NULL AUTO_INCREMENT,
    organization_name  VARCHAR(100)  NOT NULL,
    contact_person     VARCHAR(100)  NOT NULL,
    email              VARCHAR(100)  NOT NULL,
    phone              VARCHAR(20),
    country            VARCHAR(50)   NOT NULL,
    industry           VARCHAR(60),
    registered_date    DATE          NOT NULL DEFAULT (CURRENT_DATE),
    account_status     ENUM('Active','Suspended','Deactivated') NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_client PRIMARY KEY (client_id),
    CONSTRAINT uq_client_email UNIQUE (email)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. FREELANCER_SKILL : M:N  Freelancer <-> AI_Skill
-- ---------------------------------------------------------------------
CREATE TABLE freelancer_skill (
    freelancer_id      INT  NOT NULL,
    skill_id           INT  NOT NULL,
    proficiency_level  ENUM('Beginner','Intermediate','Advanced','Expert') NOT NULL,
    years_experience   TINYINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT pk_freelancer_skill PRIMARY KEY (freelancer_id, skill_id),
    CONSTRAINT chk_fs_years CHECK (years_experience <= 40),
    CONSTRAINT fk_fs_freelancer FOREIGN KEY (freelancer_id)
        REFERENCES freelancer (freelancer_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_fs_skill FOREIGN KEY (skill_id)
        REFERENCES ai_skill (skill_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. FREELANCER_SERVICE : M:N  Freelancer <-> AI_Service
-- ---------------------------------------------------------------------
CREATE TABLE freelancer_service (
    freelancer_id  INT            NOT NULL,
    service_id     INT            NOT NULL,
    quoted_rate    DECIMAL(10,2)  NOT NULL,
    CONSTRAINT pk_freelancer_service PRIMARY KEY (freelancer_id, service_id),
    CONSTRAINT chk_fsv_rate CHECK (quoted_rate > 0),
    CONSTRAINT fk_fsv_freelancer FOREIGN KEY (freelancer_id)
        REFERENCES freelancer (freelancer_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_fsv_service FOREIGN KEY (service_id)
        REFERENCES ai_service (service_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. PROJECT : posted by a client (1 Client : N Projects)
-- ---------------------------------------------------------------------
CREATE TABLE project (
    project_id    INT            NOT NULL AUTO_INCREMENT,
    client_id     INT            NOT NULL,
    service_id    INT,
    title         VARCHAR(150)   NOT NULL,
    description   TEXT           NOT NULL,
    budget        DECIMAL(10,2)  NOT NULL,
    posted_date   DATE           NOT NULL DEFAULT (CURRENT_DATE),
    deadline      DATE           NOT NULL,
    status        ENUM('Open','In Progress','Completed','Cancelled') NOT NULL DEFAULT 'Open',
    CONSTRAINT pk_project PRIMARY KEY (project_id),
    CONSTRAINT chk_project_budget CHECK (budget > 0),
    CONSTRAINT chk_project_dates CHECK (deadline > posted_date),
    CONSTRAINT fk_project_client FOREIGN KEY (client_id)
        REFERENCES client (client_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_project_service FOREIGN KEY (service_id)
        REFERENCES ai_service (service_id) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;
CREATE INDEX idx_project_status ON project (status);

-- ---------------------------------------------------------------------
-- 9. PROJECT_REQUIREMENT : M:N  Project <-> AI_Skill (required skills)
-- ---------------------------------------------------------------------
CREATE TABLE project_requirement (
    project_id      INT  NOT NULL,
    skill_id        INT  NOT NULL,
    required_level  ENUM('Beginner','Intermediate','Advanced','Expert') NOT NULL DEFAULT 'Intermediate',
    CONSTRAINT pk_project_requirement PRIMARY KEY (project_id, skill_id),
    CONSTRAINT fk_pr_project FOREIGN KEY (project_id)
        REFERENCES project (project_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_pr_skill FOREIGN KEY (skill_id)
        REFERENCES ai_skill (skill_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 10. PROPOSAL : a freelancer bids on a project (one bid per freelancer per project)
-- ---------------------------------------------------------------------
CREATE TABLE proposal (
    proposal_id     INT            NOT NULL AUTO_INCREMENT,
    project_id      INT            NOT NULL,
    freelancer_id   INT            NOT NULL,
    bid_amount      DECIMAL(10,2)  NOT NULL,
    delivery_days   SMALLINT UNSIGNED NOT NULL,
    cover_letter    TEXT,
    submitted_date  DATE           NOT NULL DEFAULT (CURRENT_DATE),
    status          ENUM('Pending','Accepted','Rejected','Withdrawn') NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_proposal PRIMARY KEY (proposal_id),
    CONSTRAINT uq_proposal_project_freelancer UNIQUE (project_id, freelancer_id),
    CONSTRAINT chk_proposal_bid CHECK (bid_amount > 0),
    CONSTRAINT chk_proposal_days CHECK (delivery_days > 0),
    CONSTRAINT fk_proposal_project FOREIGN KEY (project_id)
        REFERENCES project (project_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_proposal_freelancer FOREIGN KEY (freelancer_id)
        REFERENCES freelancer (freelancer_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE INDEX idx_proposal_status ON proposal (status);

-- ---------------------------------------------------------------------
-- 11. ASSIGNMENT : the accepted proposal becomes an assignment (1 per project)
--     paid_amount is maintained by trigger trg_payment_after_*;
--     outstanding_amount is a generated column (agreed - paid).
-- ---------------------------------------------------------------------
CREATE TABLE assignment (
    assignment_id       INT            NOT NULL AUTO_INCREMENT,
    project_id          INT            NOT NULL,
    freelancer_id       INT            NOT NULL,
    proposal_id         INT            NOT NULL,
    agreed_amount       DECIMAL(10,2)  NOT NULL,
    paid_amount         DECIMAL(10,2)  NOT NULL DEFAULT 0,
    outstanding_amount  DECIMAL(10,2)  GENERATED ALWAYS AS (agreed_amount - paid_amount) STORED,
    start_date          DATE           NOT NULL,
    end_date            DATE,
    status              ENUM('Active','Completed','Terminated') NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_assignment PRIMARY KEY (assignment_id),
    CONSTRAINT uq_assignment_project UNIQUE (project_id),
    CONSTRAINT uq_assignment_proposal UNIQUE (proposal_id),
    CONSTRAINT chk_assignment_amount CHECK (agreed_amount > 0),
    CONSTRAINT chk_assignment_paid CHECK (paid_amount >= 0 AND paid_amount <= agreed_amount),
    CONSTRAINT chk_assignment_dates CHECK (end_date IS NULL OR end_date >= start_date),
    CONSTRAINT fk_assignment_project FOREIGN KEY (project_id)
        REFERENCES project (project_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_assignment_freelancer FOREIGN KEY (freelancer_id)
        REFERENCES freelancer (freelancer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_assignment_proposal FOREIGN KEY (proposal_id)
        REFERENCES proposal (proposal_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 12. PAYMENT : (milestone) payments against an assignment
-- ---------------------------------------------------------------------
CREATE TABLE payment (
    payment_id      INT            NOT NULL AUTO_INCREMENT,
    assignment_id   INT            NOT NULL,
    amount          DECIMAL(10,2)  NOT NULL,
    payment_date    DATE           NOT NULL,
    method          ENUM('Bank Transfer','Credit Card','PayPal','Payoneer') NOT NULL,
    status          ENUM('Pending','Completed','Failed','Refunded') NOT NULL DEFAULT 'Pending',
    reference_no    VARCHAR(40),
    CONSTRAINT pk_payment PRIMARY KEY (payment_id),
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    CONSTRAINT fk_payment_assignment FOREIGN KEY (assignment_id)
        REFERENCES assignment (assignment_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 13. REVIEW : two-way reviews (client -> freelancer, freelancer -> client)
-- ---------------------------------------------------------------------
CREATE TABLE review (
    review_id      INT        NOT NULL AUTO_INCREMENT,
    assignment_id  INT        NOT NULL,
    reviewer_type  ENUM('Client','Freelancer') NOT NULL,
    rating         TINYINT    NOT NULL,
    comment        VARCHAR(500),
    review_date    DATE       NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_review PRIMARY KEY (review_id),
    CONSTRAINT uq_review_once UNIQUE (assignment_id, reviewer_type),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_review_assignment FOREIGN KEY (assignment_id)
        REFERENCES assignment (assignment_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 14. COMPLAINT : disputes handled by administrative staff
-- ---------------------------------------------------------------------
CREATE TABLE complaint (
    complaint_id      INT           NOT NULL AUTO_INCREMENT,
    assignment_id     INT           NOT NULL,
    raised_by         ENUM('Client','Freelancer') NOT NULL,
    subject           VARCHAR(120)  NOT NULL,
    details           VARCHAR(500),
    status            ENUM('Open','Under Review','Resolved','Dismissed') NOT NULL DEFAULT 'Open',
    created_date      DATE          NOT NULL DEFAULT (CURRENT_DATE),
    resolved_date     DATE,
    resolution_notes  VARCHAR(500),
    CONSTRAINT pk_complaint PRIMARY KEY (complaint_id),
    CONSTRAINT chk_complaint_dates CHECK (resolved_date IS NULL OR resolved_date >= created_date),
    CONSTRAINT fk_complaint_assignment FOREIGN KEY (assignment_id)
        REFERENCES assignment (assignment_id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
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
-- =====================================================================
-- File 03: Sample data (DML) - all tables have >= 10 records
-- All people / organisations are fictitious.
-- Statuses of projects & proposals are NOT inserted by hand: they are
-- changed by the triggers when assignments / payments are inserted.
-- =====================================================================
USE ai_freelance_platform;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- AI_CATEGORY (10)
-- ---------------------------------------------------------------------
INSERT INTO ai_category (category_name, description) VALUES
('Machine Learning',            'Classical ML: regression, classification, clustering'),
('Deep Learning',               'Neural networks and large-scale model training'),
('Natural Language Processing', 'Text analytics, chatbots, language models'),
('Computer Vision',             'Image and video understanding'),
('Generative AI',               'LLMs, image/text generation, prompt engineering'),
('Data Analytics',              'BI dashboards, statistics and predictive analytics'),
('MLOps & Deployment',          'Model packaging, CI/CD and cloud deployment'),
('AI Ethics & Governance',      'Fairness, bias auditing and compliance'),
('Reinforcement Learning',      'Agents, simulation and decision optimisation'),
('Speech & Audio AI',           'Speech recognition and audio processing');

-- ---------------------------------------------------------------------
-- AI_SKILL (16)
-- ---------------------------------------------------------------------
INSERT INTO ai_skill (skill_name, category_id) VALUES
('Scikit-learn',            1),   -- 1
('XGBoost',                 1),   -- 2
('TensorFlow',              2),   -- 3
('PyTorch',                 2),   -- 4
('Transformers / BERT',     3),   -- 5
('spaCy',                   3),   -- 6
('OpenCV',                  4),   -- 7
('YOLO Object Detection',   4),   -- 8
('LLM Prompt Engineering',  5),   -- 9
('Stable Diffusion',        5),   -- 10
('Power BI',                6),   -- 11
('Pandas & SQL',            6),   -- 12
('Docker & MLOps',          7),   -- 13
('Q-Learning',              9),   -- 14
('Speech Recognition',     10),   -- 15
('Bias Auditing',           8);   -- 16

-- ---------------------------------------------------------------------
-- AI_SERVICE (12)
-- ---------------------------------------------------------------------
INSERT INTO ai_service (service_name, description, category_id, base_price) VALUES
('Custom ML Model Development',    'End-to-end tabular ML model',               1,  800.00),  -- 1
('Deep Learning Model Training',   'Design and train neural networks',          2, 1200.00),  -- 2
('Chatbot Development',            'Domain chatbot with NLP intent handling',   3, 1000.00),  -- 3
('Sentiment Analysis',             'Opinion mining on text data',               3,  600.00),  -- 4
('Image Classification System',    'Train and ship an image classifier',        4,  900.00),  -- 5
('Object Detection Solution',      'Detect objects in images or video',         4, 1500.00),  -- 6
('Generative AI Content Pipeline', 'Automated text/image generation workflow',  5, 1300.00),  -- 7
('LLM Fine-tuning',                'Adapt a language model to a domain',        5, 2000.00),  -- 8
('Business Intelligence Dashboard','Interactive KPI dashboards',                6,  500.00),  -- 9
('Predictive Analytics',           'Forecasting and trend prediction',          6,  700.00),  -- 10
('ML Model Deployment',            'Containerise and deploy models to cloud',   7,  900.00),  -- 11
('Speech-to-Text Integration',     'ASR integration for call or media audio',  10,  850.00);  -- 12

-- ---------------------------------------------------------------------
-- FREELANCER (12)
-- ---------------------------------------------------------------------
INSERT INTO freelancer (first_name, last_name, email, phone, country, hourly_rate, bio, registered_date) VALUES
('Nimal',  'Perera',        'nimal.perera@mail.example',   '+94771000001', 'Sri Lanka', 45.00, 'ML engineer focused on tabular prediction and forecasting.', '2026-01-10'),
('Ayesha', 'Fernando',      'ayesha.f@mail.example',       '+94771000002', 'Sri Lanka', 55.00, 'NLP specialist building chatbots and text classifiers.',     '2026-01-14'),
('Kasun',  'Silva',         'kasun.silva@mail.example',    '+94771000003', 'Sri Lanka', 50.00, 'Computer vision engineer, detection and segmentation.',      '2026-02-02'),
('Dilini', 'Jayawardena',   'dilini.j@mail.example',       '+94771000004', 'Sri Lanka', 40.00, 'Data analyst and BI developer.',                             '2026-02-11'),
('Rohan',  'Wickramasinghe','rohan.w@mail.example',        '+94771000005', 'Sri Lanka', 48.00, 'MLOps engineer, Docker, cloud deployment.',                  '2026-02-20'),
('Priya',  'Nair',          'priya.nair@mail.example',     '+919800000006','India',     60.00, 'Deep learning researcher, PyTorch and TensorFlow.',          '2026-03-01'),
('Arjun',  'Mehta',         'arjun.mehta@mail.example',    '+919800000007','India',     52.00, 'Generative AI and prompt engineering consultant.',           '2026-03-09'),
('Sarah',  'Thompson',      'sarah.t@mail.example',        '+447700000008','United Kingdom', 80.00, 'Senior NLP and responsible-AI consultant.',             '2026-03-15'),
('Liam',   'O''Connor',     'liam.oconnor@mail.example',   '+353850000009','Ireland',   75.00, 'Reinforcement learning and simulation engineer.',            '2026-04-02'),
('Mei Lin','Chen',          'meilin.chen@mail.example',    '+6590000010',  'Singapore', 70.00, 'Generative AI engineer, diffusion models and LLMs.',         '2026-04-12'),
('Omar',   'Haddad',        'omar.haddad@mail.example',    '+971500000011','United Arab Emirates', 58.00, 'Speech recognition and audio ML engineer.',       '2026-05-05'),
('Hannah', 'Müller',        'hannah.mueller@mail.example', '+491700000012','Germany',   72.00, 'ML and AI-governance specialist, fairness audits.',          '2026-05-20');

-- ---------------------------------------------------------------------
-- CLIENT (11)
-- ---------------------------------------------------------------------
INSERT INTO client (organization_name, contact_person, email, phone, country, industry, registered_date) VALUES
('TechNova Solutions',     'Ravindu Gunasekara', 'contact@technova.example',    '+94112000001', 'Sri Lanka', 'Software',   '2026-01-20'),
('Ceylon Health Analytics','Dr. Malini Peris',   'info@ceylonhealth.example',   '+94112000002', 'Sri Lanka', 'Healthcare', '2026-02-05'),
('GreenLeaf Agritech',     'Chamara Dissanayake','hello@greenleaf.example',     '+94112000003', 'Sri Lanka', 'Agriculture','2026-02-18'),
('Lanka Retail Group',     'Thilini Abeysekara', 'it@lankaretail.example',      '+94112000004', 'Sri Lanka', 'Retail',     '2026-03-03'),
('BlueWave Logistics',     'Daniel Tan',         'ops@bluewave.example',        '+6560000005',  'Singapore', 'Logistics',  '2026-03-12'),
('EduSpark Academy',       'Emily Clarke',       'admin@eduspark.example',      '+442000000006','United Kingdom','Education','2026-03-28'),
('FinEdge Capital',        'Khalid Al-Mansoori', 'tech@finedge.example',        '+97140000007', 'United Arab Emirates','Finance','2026-04-09'),
('Medico Labs',            'Sunita Rao',         'research@medicolabs.example', '+912200000008','India',     'Healthcare', '2026-04-22'),
('UrbanMotion GmbH',       'Jonas Becker',       'data@urbanmotion.example',    '+4930000009',  'Germany',   'Transport',  '2026-05-14'),
('StoryForge Media',       'Alex Rivera',        'studio@storyforge.example',   '+12125550010', 'United States','Media',   '2026-06-02'),
('SkyView Telecom',        'Nuwan Rajapaksa',    'support@skyview.example',     '+94112000011', 'Sri Lanka', 'Telecom',    '2026-06-18');

-- ---------------------------------------------------------------------
-- FREELANCER_SKILL (34)
-- ---------------------------------------------------------------------
INSERT INTO freelancer_skill (freelancer_id, skill_id, proficiency_level, years_experience) VALUES
(1, 1, 'Expert',       6), (1, 2, 'Advanced',     4), (1, 12,'Advanced',     5),
(2, 5, 'Expert',       5), (2, 6, 'Advanced',     4), (2, 9, 'Advanced',     2),
(3, 7, 'Expert',       5), (3, 8, 'Advanced',     3), (3, 4, 'Advanced',     3),
(4, 11,'Expert',       6), (4, 12,'Expert',       7), (4, 1, 'Intermediate', 2),
(5, 13,'Expert',       5), (5, 3, 'Advanced',     4), (5, 4, 'Intermediate', 2),
(6, 3, 'Expert',       6), (6, 4, 'Expert',       5), (6, 5, 'Advanced',     3),
(7, 9, 'Expert',       3), (7, 10,'Advanced',     2), (7, 5, 'Advanced',     3),
(8, 5, 'Expert',       7), (8, 6, 'Expert',       6), (8, 16,'Advanced',     3),
(9, 14,'Expert',       5), (9, 4, 'Advanced',     4),
(10,7, 'Advanced',     4), (10,10,'Expert',       3), (10,8, 'Intermediate', 2),
(11,15,'Expert',       5), (11,3, 'Advanced',     3),
(12,16,'Expert',       4), (12,1, 'Advanced',     5), (12,13,'Intermediate', 2);

-- ---------------------------------------------------------------------
-- FREELANCER_SERVICE (20)
-- ---------------------------------------------------------------------
INSERT INTO freelancer_service (freelancer_id, service_id, quoted_rate) VALUES
(1, 1,  900.00), (1, 10,  750.00),
(2, 3, 1100.00), (2, 4,   650.00),
(3, 5,  950.00), (3, 6,  1600.00),
(4, 9,  520.00), (4, 10,  720.00),
(5, 11, 950.00),
(6, 2, 1250.00), (6, 3,  1050.00),
(7, 7, 1350.00), (7, 4,   600.00),
(8, 4,  700.00), (8, 3,  1150.00),
(9, 2, 1300.00),
(10,7, 1400.00), (10,8,  2100.00),
(11,12, 880.00),
(12,1,  850.00);

-- ---------------------------------------------------------------------
-- PROJECT (12) - all inserted as 'Open'; triggers change the status later
-- ---------------------------------------------------------------------
INSERT INTO project (client_id, service_id, title, description, budget, posted_date, deadline) VALUES
(1,  3, 'Customer Support Chatbot',            'Build an NLP chatbot for first-line customer support.',         2500.00, '2026-05-10', '2026-08-30'),  -- 1
(2,  5, 'Chest X-ray Image Classifier',        'CNN classifier to flag abnormal chest X-rays.',                 4000.00, '2026-05-20', '2026-09-30'),  -- 2
(3,  6, 'Crop Disease Detection',              'YOLO-based detection of leaf diseases from field photos.',      3500.00, '2026-06-01', '2026-09-30'),  -- 3
(4, 10, 'Sales Demand Forecasting',            'Forecast weekly demand for 200 retail SKUs.',                   2200.00, '2026-06-15', '2026-08-31'),  -- 4
(5, 11, 'Deploy Route-Optimisation Model',     'Containerise and deploy the routing model on cloud.',           1800.00, '2026-07-01', '2026-09-15'),  -- 5
(6,  4, 'Student Feedback Sentiment Analysis', 'Sentiment and topic analysis of course feedback.',              1200.00, '2026-07-10', '2026-08-31'),  -- 6
(7,  1, 'Credit Risk Scoring Model',           'Gradient-boosted credit scoring with fairness checks.',         5000.00, '2026-07-20', '2026-11-15'),  -- 7
(8,  9, 'Hospital KPI Dashboard',              'Power BI dashboard for hospital operational KPIs.',             1500.00, '2026-09-01', '2027-01-31'),  -- 8
(9,  2, 'Traffic Prediction Network',          'Deep model for short-term urban traffic prediction.',           4500.00, '2026-09-10', '2027-02-28'),  -- 9
(10, 7, 'Generative Script Writing Pipeline',  'LLM + image pipeline for storyboard drafts.',                   3000.00, '2026-10-05', '2027-01-15'),  -- 10
(11,12, 'Call-centre Speech-to-Text',          'Transcribe call-centre audio in English and Sinhala.',          2800.00, '2026-11-10', '2027-02-28'),  -- 11
(1,  8, 'Domain LLM Fine-tuning',              'Fine-tune an LLM on internal support documentation.',           6000.00, '2026-08-05', '2026-12-31');  -- 12

-- ---------------------------------------------------------------------
-- PROJECT_REQUIREMENT (24)
-- ---------------------------------------------------------------------
INSERT INTO project_requirement (project_id, skill_id, required_level) VALUES
(1, 5, 'Advanced'),     (1, 9, 'Intermediate'),
(2, 3, 'Advanced'),     (2, 7, 'Advanced'),
(3, 8, 'Advanced'),     (3, 7, 'Intermediate'),
(4, 1, 'Advanced'),     (4, 12,'Intermediate'),
(5, 13,'Advanced'),
(6, 5, 'Intermediate'), (6, 6, 'Intermediate'),
(7, 1, 'Advanced'),     (7, 2, 'Intermediate'), (7, 16,'Intermediate'),
(8, 11,'Advanced'),     (8, 12,'Intermediate'),
(9, 4, 'Advanced'),     (9, 3, 'Intermediate'),
(10,9, 'Advanced'),     (10,10,'Intermediate'),
(11,15,'Advanced'),     (11,3, 'Intermediate'),
(12,5, 'Advanced'),     (12,9, 'Advanced');

-- ---------------------------------------------------------------------
-- PROPOSAL (27) - all Pending; triggers set Accepted / Rejected
-- ---------------------------------------------------------------------
INSERT INTO proposal (project_id, freelancer_id, bid_amount, delivery_days, cover_letter, submitted_date) VALUES
(1, 2, 2400.00, 30, 'Intent-based chatbot with fallback to human agent.',      '2026-05-12'),  -- 1
(1, 6, 2600.00, 35, 'Transformer-based dialogue model.',                        '2026-05-13'),  -- 2
(1, 8, 2500.00, 28, 'Rasa + BERT pipeline with analytics.',                     '2026-05-15'),  -- 3
(2, 3, 3900.00, 40, 'ResNet fine-tuning with augmentation and Grad-CAM.',       '2026-05-22'),  -- 4
(2, 6, 4200.00, 45, 'Ensemble CNN with explainability report.',                 '2026-05-25'),  -- 5
(3, 3, 3400.00, 38, 'YOLOv8 trained on a labelled leaf dataset.',               '2026-06-03'),  -- 6
(3,10, 3600.00, 42, 'Synthetic data augmentation + YOLO.',                      '2026-06-05'),  -- 7
(4, 1, 2100.00, 25, 'Gradient boosting with hierarchical forecasting.',         '2026-06-17'),  -- 8
(4, 4, 2250.00, 30, 'Time-series features and Power BI hand-over.',             '2026-06-18'),  -- 9
(4, 7, 2300.00, 28, 'Prophet + XGBoost blend.',                                 '2026-06-20'),  -- 10
(5, 5, 1750.00, 20, 'Dockerised model served via REST on cloud.',               '2026-07-03'),  -- 11
(5,12, 1900.00, 22, 'CI/CD pipeline with monitoring.',                          '2026-07-05'),  -- 12
(6, 8, 1150.00, 14, 'BERT sentiment + topic modelling.',                        '2026-07-12'),  -- 13
(6, 2, 1250.00, 15, 'spaCy pipeline with dashboard.',                           '2026-07-13'),  -- 14
(6, 7, 1200.00, 16, 'LLM-assisted labelling and analysis.',                     '2026-07-14'),  -- 15
(7,12, 4800.00, 50, 'Credit model with bias audit report.',                     '2026-07-22'),  -- 16
(7, 1, 5000.00, 55, 'Stacked ensemble and scorecard.',                          '2026-07-24'),  -- 17
(8, 4, 1450.00, 21, 'Interactive KPI dashboard with drill-downs.',              '2026-09-03'),  -- 18
(8, 7, 1550.00, 24, 'Dashboard with natural-language query layer.',             '2026-09-05'),  -- 19
(9, 9, 4400.00, 60, 'Graph-based spatio-temporal model.',                       '2026-09-12'),  -- 20
(9, 6, 4600.00, 55, 'Transformer forecasting model.',                           '2026-09-14'),  -- 21
(10,10,2900.00, 35, 'Diffusion storyboards + LLM script drafts.',               '2026-10-07'),  -- 22
(10, 7,3100.00, 40, 'Prompt-chained generative workflow.',                      '2026-10-09'),  -- 23
(11,11,2750.00, 30, 'Whisper-based ASR with Sinhala fine-tuning.',              '2026-11-12'),  -- 24
(11, 6,2850.00, 33, 'Custom ASR with TensorFlow.',                              '2026-11-14'),  -- 25
(11, 2,2900.00, 35, 'ASR + NLP post-processing for call summaries.',            '2026-11-16'),  -- 26
(12, 8,5900.00, 70, 'LoRA fine-tuning with evaluation suite.',                  '2026-08-07');  -- 27

-- ---------------------------------------------------------------------
-- ASSIGNMENT (10) - TRIGGERS set project In Progress, proposal Accepted/Rejected
-- ---------------------------------------------------------------------
INSERT INTO assignment (project_id, freelancer_id, proposal_id, agreed_amount, start_date) VALUES
(1,  2,  1, 2400.00, '2026-05-25'),
(2,  3,  4, 3900.00, '2026-06-05'),
(3,  3,  6, 3400.00, '2026-06-18'),
(4,  1,  8, 2100.00, '2026-07-01'),
(5,  5, 11, 1750.00, '2026-07-10'),
(6,  8, 13, 1150.00, '2026-07-15'),
(7, 12, 16, 4800.00, '2026-08-01'),
(8,  4, 18, 1450.00, '2026-09-15'),
(9,  9, 20, 4400.00, '2026-10-01'),
(10,10, 22, 2900.00, '2026-10-20');

-- ---------------------------------------------------------------------
-- PAYMENT (17) - TRIGGER updates assignment.paid_amount / outstanding
-- ---------------------------------------------------------------------
INSERT INTO payment (assignment_id, amount, payment_date, method, status, reference_no) VALUES
(1, 1200.00, '2026-05-26', 'Bank Transfer', 'Completed', 'PAY-0001'),
(1, 1200.00, '2026-07-28', 'Bank Transfer', 'Completed', 'PAY-0002'),
(2, 1950.00, '2026-06-06', 'Credit Card',   'Completed', 'PAY-0003'),
(2, 1950.00, '2026-08-25', 'Credit Card',   'Completed', 'PAY-0004'),
(3, 1700.00, '2026-06-19', 'PayPal',        'Completed', 'PAY-0005'),
(3, 1700.00, '2026-09-05', 'PayPal',        'Completed', 'PAY-0006'),
(4, 2100.00, '2026-08-20', 'Bank Transfer', 'Completed', 'PAY-0007'),
(5,  875.00, '2026-07-11', 'Payoneer',      'Completed', 'PAY-0008'),
(5,  875.00, '2026-08-30', 'Payoneer',      'Completed', 'PAY-0009'),
(6, 1150.00, '2026-08-12', 'PayPal',        'Completed', 'PAY-0010'),
(7, 2400.00, '2026-08-02', 'Bank Transfer', 'Completed', 'PAY-0011'),
(7, 2400.00, '2026-10-25', 'Bank Transfer', 'Completed', 'PAY-0012'),
(8,  725.00, '2026-09-16', 'Credit Card',   'Completed', 'PAY-0013'),
(8,  725.00, '2026-12-01', 'Credit Card',   'Pending',   'PAY-0014'),
(9, 2200.00, '2026-10-02', 'Credit Card',   'Failed',    'PAY-0015'),
(9, 2200.00, '2026-10-05', 'Bank Transfer', 'Completed', 'PAY-0016'),
(10,1450.00, '2026-10-21', 'PayPal',        'Completed', 'PAY-0017');

-- ---------------------------------------------------------------------
-- Complete assignments 1-7 (TRIGGER sets the project to Completed)
-- ---------------------------------------------------------------------
UPDATE assignment SET status = 'Completed', end_date = '2026-08-10' WHERE assignment_id = 1;
UPDATE assignment SET status = 'Completed', end_date = '2026-09-12' WHERE assignment_id = 2;
UPDATE assignment SET status = 'Completed', end_date = '2026-09-20' WHERE assignment_id = 3;
UPDATE assignment SET status = 'Completed', end_date = '2026-08-18' WHERE assignment_id = 4;
UPDATE assignment SET status = 'Completed', end_date = '2026-08-28' WHERE assignment_id = 5;
UPDATE assignment SET status = 'Completed', end_date = '2026-08-10' WHERE assignment_id = 6;
UPDATE assignment SET status = 'Completed', end_date = '2026-10-30' WHERE assignment_id = 7;

-- Project 12 was cancelled by the client; its only proposal is withdrawn
UPDATE project  SET status = 'Cancelled' WHERE project_id  = 12;
UPDATE proposal SET status = 'Withdrawn' WHERE proposal_id = 27;

-- ---------------------------------------------------------------------
-- REVIEW (12) - only allowed for completed assignments (trigger-enforced)
-- ---------------------------------------------------------------------
INSERT INTO review (assignment_id, reviewer_type, rating, comment, review_date) VALUES
(1, 'Client',     5, 'Excellent chatbot, delivered ahead of schedule.',           '2026-08-12'),
(1, 'Freelancer', 5, 'Clear requirements and prompt payments.',                   '2026-08-13'),
(2, 'Client',     4, 'Accurate model; documentation could be more detailed.',     '2026-09-14'),
(2, 'Freelancer', 5, 'Very professional client.',                                 '2026-09-15'),
(3, 'Client',     5, 'Detection accuracy exceeded expectations.',                 '2026-09-22'),
(3, 'Freelancer', 4, 'Good communication, scope grew a little.',                  '2026-09-23'),
(4, 'Client',     4, 'Solid forecasts, delivered on time.',                       '2026-08-20'),
(5, 'Client',     5, 'Smooth deployment and great hand-over notes.',              '2026-08-30'),
(5, 'Freelancer', 5, 'Responsive and organised client.',                          '2026-08-31'),
(6, 'Client',     3, 'Useful analysis but needed several revisions.',             '2026-08-12'),
(6, 'Freelancer', 4, 'Feedback was constructive.',                                '2026-08-13'),
(7, 'Client',     5, 'Thorough fairness audit and a strong model.',               '2026-11-02');

-- ---------------------------------------------------------------------
-- COMPLAINT (10)
-- ---------------------------------------------------------------------
INSERT INTO complaint (assignment_id, raised_by, subject, details, status, created_date, resolved_date, resolution_notes) VALUES
(2,  'Client',     'Milestone delay',            'First milestone delivered a week late.',                 'Resolved',     '2026-07-10', '2026-07-14', 'Freelancer agreed a revised schedule.'),
(3,  'Freelancer', 'Scope creep',                'Client requested extra classes not in the brief.',       'Resolved',     '2026-08-02', '2026-08-06', 'Scope documented; bonus payment agreed.'),
(6,  'Client',     'Revision requests',          'Report needed multiple revisions.',                      'Dismissed',    '2026-08-05', '2026-08-08', 'Revisions were within the agreed scope.'),
(8,  'Freelancer', 'Milestone 2 payment pending','Second payment still pending after delivery.',           'Under Review', '2026-12-01', NULL,         NULL),
(9,  'Freelancer', 'Payment failed',             'First card payment failed.',                             'Resolved',     '2026-10-03', '2026-10-05', 'Client paid by bank transfer.'),
(10, 'Client',     'Communication gaps',         'Freelancer unresponsive for several days.',              'Open',         '2026-11-25', NULL,         NULL),
(5,  'Client',     'Missing documentation',      'Deployment guide not included at first hand-over.',      'Resolved',     '2026-08-20', '2026-08-22', 'Documentation supplied.'),
(7,  'Freelancer', 'Requirement change',         'Fairness metrics changed mid-project.',                  'Resolved',     '2026-09-15', '2026-09-20', 'Change order approved.'),
(1,  'Client',     'Minor bug after delivery',   'Fallback flow failed for one intent.',                   'Resolved',     '2026-08-15', '2026-08-16', 'Hot-fix released.'),
(4,  'Freelancer', 'Late payment',               'Final payment arrived after the agreed date.',           'Resolved',     '2026-08-19', '2026-08-20', 'Payment released by admin.');
