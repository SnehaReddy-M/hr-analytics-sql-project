-- ============================================================
-- HR ANALYTICS DASHBOARD — DATABASE SCHEMA
-- Dialect: PostgreSQL 13+
-- ============================================================

DROP TABLE IF EXISTS attrition_events CASCADE;
DROP TABLE IF EXISTS performance_reviews CASCADE;
DROP TABLE IF EXISTS leaves CASCADE;
DROP TABLE IF EXISTS attendance CASCADE;
DROP TABLE IF EXISTS salaries CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS job_titles CASCADE;
DROP TABLE IF EXISTS departments CASCADE;

CREATE TABLE departments (
    department_id   SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE job_titles (
    job_title_id    SERIAL PRIMARY KEY,
    title_name      VARCHAR(100) NOT NULL,
    job_level       VARCHAR(50)                 -- Junior, Mid, Senior, Lead, Manager
);

CREATE TABLE employees (
    employee_id      SERIAL PRIMARY KEY,
    first_name        VARCHAR(100) NOT NULL,
    last_name         VARCHAR(100) NOT NULL,
    gender            VARCHAR(20),
    date_of_birth     DATE,
    hire_date         DATE NOT NULL,
    termination_date  DATE,                     -- NULL = still employed
    department_id     INT REFERENCES departments(department_id),
    job_title_id      INT REFERENCES job_titles(job_title_id),
    manager_id        INT REFERENCES employees(employee_id),
    employment_type   VARCHAR(30),               -- Full-time, Part-time, Contract
    status            VARCHAR(20) DEFAULT 'Active', -- Active, Terminated, On Leave
    location          VARCHAR(100)
);

CREATE TABLE salaries (
    salary_id       SERIAL PRIMARY KEY,
    employee_id     INT REFERENCES employees(employee_id),
    base_salary     NUMERIC(12,2) NOT NULL,
    currency        VARCHAR(10) DEFAULT 'USD',
    effective_date  DATE NOT NULL,
    end_date        DATE                         -- NULL = current salary row
);

CREATE TABLE attendance (
    attendance_id   SERIAL PRIMARY KEY,
    employee_id     INT REFERENCES employees(employee_id),
    work_date       DATE NOT NULL,
    status          VARCHAR(20) NOT NULL,        -- Present, Absent, Half-day, Leave
    hours_worked    NUMERIC(4,2)
);

CREATE TABLE leaves (
    leave_id        SERIAL PRIMARY KEY,
    employee_id     INT REFERENCES employees(employee_id),
    leave_type      VARCHAR(50),                 -- Sick, Vacation, Parental, Unpaid
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    status          VARCHAR(20) DEFAULT 'Approved'
);

CREATE TABLE performance_reviews (
    review_id       SERIAL PRIMARY KEY,
    employee_id     INT REFERENCES employees(employee_id),
    review_period   VARCHAR(20),                 -- e.g. 'Q1-2026'
    rating          NUMERIC(3,1),                -- 1.0 - 5.0
    review_date     DATE
);

CREATE TABLE attrition_events (
    attrition_id    SERIAL PRIMARY KEY,
    employee_id     INT REFERENCES employees(employee_id),
    exit_date       DATE NOT NULL,
    exit_type       VARCHAR(30),                 -- Voluntary, Involuntary, Retirement
    exit_reason     VARCHAR(200)
);

-- Indexes for dashboard query performance
CREATE INDEX idx_employees_dept       ON employees(department_id);
CREATE INDEX idx_employees_status     ON employees(status);
CREATE INDEX idx_salaries_employee    ON salaries(employee_id);
CREATE INDEX idx_attendance_employee  ON attendance(employee_id, work_date);
CREATE INDEX idx_leaves_employee      ON leaves(employee_id);
CREATE INDEX idx_reviews_employee     ON performance_reviews(employee_id);
CREATE INDEX idx_attrition_employee   ON attrition_events(employee_id);
