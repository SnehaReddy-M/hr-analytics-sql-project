-- ============================================================
-- HR ANALYTICS DASHBOARD — SYNTHETIC SEED DATA
-- Generates ~150 employees with realistic hire/exit/salary/
-- attendance/leave/performance history using set-based SQL
-- (no external scripts needed — pure PostgreSQL).
-- ============================================================

SET seed TO 0.42;

-- ------------------------------------------------------------
-- Reference data
-- ------------------------------------------------------------

INSERT INTO departments (department_name) VALUES
('Engineering'), ('Sales'), ('Marketing'), ('Human Resources'),
('Finance'), ('Customer Support'), ('Product'), ('Operations');

INSERT INTO job_titles (title_name, job_level) VALUES
('Software Engineer', 'Mid'),
('Senior Software Engineer', 'Senior'),
('Engineering Manager', 'Manager'),
('Sales Executive', 'Junior'),
('Account Manager', 'Mid'),
('Sales Director', 'Manager'),
('Marketing Specialist', 'Junior'),
('Marketing Manager', 'Manager'),
('HR Generalist', 'Mid'),
('HR Business Partner', 'Senior'),
('Financial Analyst', 'Mid'),
('Finance Manager', 'Manager'),
('Support Representative', 'Junior'),
('Support Team Lead', 'Senior'),
('Product Manager', 'Senior'),
('Operations Analyst', 'Mid');

-- ------------------------------------------------------------
-- Employees (150 rows, hire dates over the last 5 years)
-- ------------------------------------------------------------

INSERT INTO employees
    (first_name, last_name, gender, date_of_birth, hire_date, department_id, job_title_id, employment_type, location, status)
SELECT
    (ARRAY['James','Maria','David','Priya','Wei','Fatima','John','Sofia','Liam','Ananya',
           'Carlos','Emma','Noah','Aisha','Yuki','Mohammed','Olivia','Ethan','Chloe','Raj'])[1 + floor(random()*20)::int],
    (ARRAY['Smith','Garcia','Johnson','Patel','Chen','Khan','Williams','Rossi','Brown','Sharma',
           'Martinez','Davis','Miller','Ahmed','Tanaka','Ali','Wilson','Moore','Taylor','Kumar'])[1 + floor(random()*20)::int],
    (ARRAY['Male','Female','Non-binary'])[1 + floor(random()* (CASE WHEN random() < 0.05 THEN 3 ELSE 2 END))::int],
    DATE '1975-01-01' + (random()*15000)::int,
    DATE '2021-01-01' + (random()*1900)::int,
    1 + floor(random()*8)::int,
    1 + floor(random()*16)::int,
    (ARRAY['Full-time','Full-time','Full-time','Part-time','Contract'])[1 + floor(random()*5)::int],
    (ARRAY['New York','San Francisco','Austin','Chicago','Remote','London','Bangalore'])[1 + floor(random()*7)::int],
    'Active'
FROM generate_series(1, 150);

-- Assign managers (roughly one manager per ~8 employees within same department)
UPDATE employees e
SET manager_id = m.employee_id
FROM (
    SELECT employee_id, department_id,
           ROW_NUMBER() OVER (PARTITION BY department_id ORDER BY employee_id) AS rn
    FROM employees
) m
WHERE e.department_id = m.department_id
  AND m.rn = 1
  AND e.employee_id <> m.employee_id;

-- ------------------------------------------------------------
-- Terminate ~18% of employees (creates realistic attrition)
-- ------------------------------------------------------------

WITH to_terminate AS (
    SELECT employee_id, hire_date
    FROM employees
    ORDER BY random()
    LIMIT (SELECT ROUND(COUNT(*) * 0.18) FROM employees)
)
UPDATE employees e
SET status = 'Terminated',
    termination_date = t.hire_date + (200 + (random()*900)::int)
FROM to_terminate t
WHERE e.employee_id = t.employee_id
  AND t.hire_date + (200 + (random()*900)::int) < CURRENT_DATE;

INSERT INTO attrition_events (employee_id, exit_date, exit_type, exit_reason)
SELECT employee_id, termination_date,
       (ARRAY['Voluntary','Voluntary','Voluntary','Involuntary','Retirement'])[1 + floor(random()*5)::int],
       (ARRAY['Better opportunity','Relocation','Compensation','Career growth',
              'Performance','Restructuring','Work-life balance','Retirement'])[1 + floor(random()*8)::int]
FROM employees
WHERE status = 'Terminated';

-- ------------------------------------------------------------
-- Salaries (one current row per employee, band by job level)
-- ------------------------------------------------------------

INSERT INTO salaries (employee_id, base_salary, effective_date, end_date)
SELECT e.employee_id,
       CASE jt.job_level
           WHEN 'Junior'  THEN 45000 + (random()*15000)::int
           WHEN 'Mid'     THEN 65000 + (random()*20000)::int
           WHEN 'Senior'  THEN 95000 + (random()*25000)::int
           WHEN 'Manager' THEN 120000 + (random()*40000)::int
           ELSE 60000
       END,
       e.hire_date,
       NULL
FROM employees e
JOIN job_titles jt ON e.job_title_id = jt.job_title_id;

-- ------------------------------------------------------------
-- Attendance (last 90 days, active employees, weekdays only)
-- ------------------------------------------------------------

INSERT INTO attendance (employee_id, work_date, status, hours_worked)
SELECT e.employee_id, d::date,
       CASE
           WHEN random() < 0.05 THEN 'Absent'
           WHEN random() < 0.08 THEN 'Half-day'
           WHEN random() < 0.10 THEN 'Leave'
           ELSE 'Present'
       END,
       CASE WHEN random() < 0.05 THEN 0 ELSE ROUND((7 + random()*2)::numeric, 2) END
FROM employees e
CROSS JOIN generate_series(CURRENT_DATE - INTERVAL '90 days', CURRENT_DATE, INTERVAL '1 day') d
WHERE e.status = 'Active'
  AND EXTRACT(ISODOW FROM d) < 6;   -- Mon-Fri only

-- ------------------------------------------------------------
-- Leaves (sampled subset of employees)
-- ------------------------------------------------------------

INSERT INTO leaves (employee_id, leave_type, start_date, end_date, status)
SELECT employee_id,
       (ARRAY['Sick','Vacation','Parental','Unpaid'])[1 + floor(random()*4)::int],
       d,
       d + (1 + floor(random()*7)::int),
       'Approved'
FROM (
    SELECT employee_id,
           CURRENT_DATE - (floor(random()*180)::int) AS d
    FROM employees
    WHERE status = 'Active'
    ORDER BY random()
    LIMIT 60
) sub;

-- ------------------------------------------------------------
-- Performance reviews (last 2 quarters, active employees)
-- ------------------------------------------------------------

INSERT INTO performance_reviews (employee_id, review_period, rating, review_date)
SELECT employee_id, period,
       ROUND((2.5 + random()*2.5)::numeric, 1),
       review_date
FROM employees
CROSS JOIN (
    VALUES ('Q1-2026', DATE '2026-03-25'), ('Q2-2026', DATE '2026-06-25')
) AS periods(period, review_date)
WHERE status = 'Active';
