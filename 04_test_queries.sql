-- =====================================================================
-- File 04: Test queries - demonstrates functions, views, procedures, triggers
-- (run with: mysql --force --default-character-set=utf8mb4 -t < 04_test_queries.sql)
-- Statements marked "EXPECTED ERROR" prove that the integrity rules work.
-- =====================================================================
USE ai_freelance_platform;

-- ---- UDFs -----------------------------------------------------------
SELECT fn_platform_fee(800) AS fee_800, fn_platform_fee(2000) AS fee_2000, fn_platform_fee(4000) AS fee_4000;
SELECT fn_freelancer_avg_rating(3) AS kasun_rating, fn_client_avg_rating(1) AS technova_rating;
SELECT fn_freelancer_net_earnings(3) AS kasun_net_earnings;

-- ---- Views ----------------------------------------------------------
SELECT * FROM vw_freelancer_project_summary ORDER BY gross_earnings DESC;
SELECT * FROM vw_client_project_summary;
SELECT * FROM vw_project_payment_summary;
SELECT * FROM vw_ai_service_report ORDER BY projects_requested DESC;
SELECT * FROM vw_monthly_revenue;
SELECT * FROM vw_open_projects;

-- ---- Stored procedures ----------------------------------------------
CALL sp_find_freelancers_by_skill('Transformers / BERT', 'Advanced');
CALL sp_match_freelancers_to_project(11);
CALL sp_freelancer_report(3);
CALL sp_revenue_report('2026-06-01', '2026-12-31');

-- Create a project, add requirements, submit proposal, award it (full workflow)
CALL sp_create_project(2, 10, 'Patient Readmission Prediction', 'Predict 30-day readmission risk.', 3200.00, '2027-03-31', @new_project);
CALL sp_add_project_requirement(@new_project, 1, 'Advanced');
CALL sp_add_project_requirement(@new_project, 12, 'Intermediate');
CALL sp_submit_proposal(@new_project, 1, 3100.00, 30, 'Gradient boosting with SHAP explanations.', @new_proposal);
CALL sp_submit_proposal(@new_project, 12, 3300.00, 35, 'Fairness-aware readmission model.', @other_proposal);
SELECT project_id, status FROM project WHERE project_id = @new_project;                 -- Open
CALL sp_award_project(@new_proposal, CURRENT_DATE, @new_assignment);
SELECT project_id, status FROM project WHERE project_id = @new_project;                 -- In Progress (trigger)
SELECT proposal_id, freelancer_id, status FROM proposal WHERE project_id = @new_project; -- Accepted / Rejected (trigger)

-- Payment trigger: paid / outstanding amounts update automatically
INSERT INTO payment (assignment_id, amount, payment_date, method, status)
VALUES (@new_assignment, 1000.00, CURRENT_DATE, 'Bank Transfer', 'Completed');
SELECT assignment_id, agreed_amount, paid_amount, outstanding_amount FROM assignment WHERE assignment_id = @new_assignment;

-- ---- EXPECTED ERRORS (integrity rules) -------------------------------
INSERT INTO payment (assignment_id, amount, payment_date, method, status)
VALUES (@new_assignment, 5000.00, CURRENT_DATE, 'PayPal', 'Completed');                  -- EXPECTED ERROR: overpayment
INSERT INTO review (assignment_id, reviewer_type, rating, comment)
VALUES (@new_assignment, 'Client', 5, 'Too early');                                       -- EXPECTED ERROR: assignment not completed
INSERT INTO review (assignment_id, reviewer_type, rating, comment)
VALUES (1, 'Client', 9, 'Bad rating');                                                    -- EXPECTED ERROR: rating CHECK / duplicate
CALL sp_submit_proposal(1, 4, 100.00, 5, 'Late bid', @x);                                -- EXPECTED ERROR: project not open
CALL sp_create_project(1, 3, 'Past deadline', 'x', 100, '2020-01-01', @y);               -- EXPECTED ERROR: deadline in the past
INSERT INTO assignment (project_id, freelancer_id, proposal_id, agreed_amount, start_date)
VALUES (1, 2, 1, 100, CURRENT_DATE);                                                      -- EXPECTED ERROR: project not open
