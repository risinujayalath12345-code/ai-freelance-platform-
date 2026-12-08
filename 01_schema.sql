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
