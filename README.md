# AI Projects & Services Freelancing Platform (PUSL2019 C1)

Relational database (MySQL 8 / MariaDB 10.5+) for an AI freelancing marketplace.

## Run order
    mysql --default-character-set=utf8mb4 < sql/01_schema.sql
    mysql --default-character-set=utf8mb4 < sql/02_programmability.sql
    mysql --default-character-set=utf8mb4 < sql/03_sample_data.sql
    mysql --force --default-character-set=utf8mb4 -t < sql/04_test_queries.sql
(or load `sql/freelancing_platform_full.sql` in one go).

## Contents
- 14 tables, 3NF, PK/FK/UNIQUE/CHECK constraints
- 4 UDFs, 8 triggers, 6 views, 8 stored procedures
- 10+ sample rows per table; project/proposal/assignment statuses are set by triggers
- `04_test_queries.sql` demonstrates everything, including expected-error integrity tests
