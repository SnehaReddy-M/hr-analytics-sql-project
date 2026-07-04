-- ============================================================
-- HR ANALYTICS DASHBOARD — CORE KPI VIEWS
-- Each view backs one widget/chart on the dashboard.
-- ============================================================

-- 1. Headcount by department (current active employees)
CREATE OR REPLACE VIEW vw_headcount_by_department AS
SELECT d.department_name,
       COUNT(e.employee_id) AS headcount
FROM employees e
JOIN departments d ON e.department_id = d.department_id
WHERE e.status = 'Active'
GROUP BY d.department_name
ORDER BY headcount DESC;

-- 2. Monthly hiring trend
CREATE OR REPLACE VIEW vw_hiring_trend AS
SELECT DATE_TRUNC('month', hire_date)::date AS hire_month,
       COUNT(*) AS hires
FROM employees
GROUP BY DATE_TRUNC('month', hire_date)
ORDER BY hire_month;

-- 3. Monthly attrition trend + rate
CREATE OR REPLACE VIEW vw_attrition_trend AS
WITH monthly_exits AS (
    SELECT DATE_TRUNC('month', exit_date)::date AS exit_month,
           COUNT(*) AS exits
    FROM attrition_events
    GROUP BY DATE_TRUNC('month', exit_date)
),
monthly_headcount AS (
    SELECT gs::date AS month,
           COUNT(e.employee_id) AS avg_headcount
    FROM generate_series(
             (SELECT MIN(hire_date) FROM employees),
             CURRENT_DATE,
             interval '1 month'
         ) gs
    LEFT JOIN employees e
      ON e.hire_date <= gs
     AND (e.termination_date IS NULL OR e.termination_date >= gs)
    GROUP BY gs
)
SELECT mh.month,
       COALESCE(me.exits, 0) AS exits,
       mh.avg_headcount,
       ROUND(COALESCE(me.exits, 0)::numeric / NULLIF(mh.avg_headcount, 0) * 100, 2) AS attrition_rate_pct
FROM monthly_headcount mh
LEFT JOIN monthly_exits me ON me.exit_month = mh.month
ORDER BY mh.month;

-- 4. Overall attrition rate (rolling 12 months)
CREATE OR REPLACE VIEW vw_attrition_rate_12mo AS
SELECT ROUND(
    (SELECT COUNT(*) FROM attrition_events WHERE exit_date >= CURRENT_DATE - INTERVAL '12 months')::numeric
    / NULLIF((SELECT COUNT(*) FROM employees
              WHERE status = 'Active' OR termination_date >= CURRENT_DATE - INTERVAL '12 months'), 0) * 100, 2
) AS attrition_rate_pct;

-- 5. Average tenure (years) by department
CREATE OR REPLACE VIEW vw_avg_tenure_by_department AS
SELECT d.department_name,
       ROUND(AVG(
           EXTRACT(EPOCH FROM (COALESCE(e.termination_date, CURRENT_DATE) - e.hire_date)) / (365.25*86400)
       ), 2) AS avg_tenure_years
FROM employees e
JOIN departments d ON e.department_id = d.department_id
GROUP BY d.department_name
ORDER BY avg_tenure_years DESC;

-- 6. Gender diversity ratio by department
CREATE OR REPLACE VIEW vw_gender_diversity AS
SELECT d.department_name,
       e.gender,
       COUNT(*) AS headcount,
       ROUND(COUNT(*)::numeric / SUM(COUNT(*)) OVER (PARTITION BY d.department_name) * 100, 2) AS pct_of_dept
FROM employees e
JOIN departments d ON e.department_id = d.department_id
WHERE e.status = 'Active'
GROUP BY d.department_name, e.gender;

-- 7. Salary distribution by department & job level
CREATE OR REPLACE VIEW vw_salary_by_department AS
SELECT d.department_name,
       jt.job_level,
       ROUND(AVG(s.base_salary), 2) AS avg_salary,
       MIN(s.base_salary) AS min_salary,
       MAX(s.base_salary) AS max_salary
FROM employees e
JOIN departments d ON e.department_id = d.department_id
JOIN job_titles jt ON e.job_title_id = jt.job_title_id
JOIN salaries s ON s.employee_id = e.employee_id AND s.end_date IS NULL
WHERE e.status = 'Active'
GROUP BY d.department_name, jt.job_level
ORDER BY d.department_name, avg_salary DESC;

-- 8. Absenteeism rate by department (last 30 days)
CREATE OR REPLACE VIEW vw_absenteeism_rate AS
SELECT d.department_name,
       ROUND(
           SUM(CASE WHEN a.status = 'Absent' THEN 1 ELSE 0 END)::numeric
           / NULLIF(COUNT(*), 0) * 100, 2
       ) AS absenteeism_rate_pct
FROM attendance a
JOIN employees e ON a.employee_id = e.employee_id
JOIN departments d ON e.department_id = d.department_id
WHERE a.work_date >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY d.department_name
ORDER BY absenteeism_rate_pct DESC;

-- 9. Average performance rating by department & review period
CREATE OR REPLACE VIEW vw_avg_performance_by_department AS
SELECT d.department_name,
       pr.review_period,
       ROUND(AVG(pr.rating), 2) AS avg_rating
FROM performance_reviews pr
JOIN employees e ON pr.employee_id = e.employee_id
JOIN departments d ON e.department_id = d.department_id
GROUP BY d.department_name, pr.review_period
ORDER BY pr.review_period, avg_rating DESC;

-- 10. Employees currently on leave
CREATE OR REPLACE VIEW vw_current_on_leave AS
SELECT e.employee_id, e.first_name, e.last_name, d.department_name,
       l.leave_type, l.start_date, l.end_date
FROM leaves l
JOIN employees e ON l.employee_id = e.employee_id
JOIN departments d ON e.department_id = d.department_id
WHERE CURRENT_DATE BETWEEN l.start_date AND l.end_date
  AND l.status = 'Approved';

-- 11. Top voluntary exit reasons
CREATE OR REPLACE VIEW vw_top_exit_reasons AS
SELECT exit_reason, COUNT(*) AS occurrences
FROM attrition_events
WHERE exit_type = 'Voluntary'
GROUP BY exit_reason
ORDER BY occurrences DESC;
