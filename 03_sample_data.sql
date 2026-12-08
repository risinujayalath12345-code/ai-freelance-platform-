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
