-- ============================================================
-- HR ANALYTICS DASHBOARD — ADVANCED ANALYTICS QUERIES
-- These are standalone queries (not views) that demonstrate
-- window functions, CTEs, ranking, and cohort analysis —
-- useful talking points for interviews.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Rank employees by salary within their department
--    (window function: RANK)
-- ------------------------------------------------------------
SELECT e.employee_id, e.first_name, e.last_name, d.department_name,
       s.base_salary,
       RANK() OVER (PARTITION BY d.department_name ORDER BY s.base_salary DESC) AS salary_rank_in_dept
FROM employees e
JOIN departments d ON e.department_id = d.department_id
JOIN salaries s ON s.employee_id = e.employee_id AND s.end_date IS NULL
WHERE e.status = 'Active'
ORDER BY d.department_name, salary_rank_in_dept;

-- ------------------------------------------------------------
-- 2. Hiring cohort retention analysis
--    What % of each quarterly hiring cohort is still employed?
-- ------------------------------------------------------------
WITH cohorts AS (
    SELECT employee_id,
           DATE_TRUNC('quarter', hire_date)::date AS cohort_quarter,
           status
    FROM employees
)
SELECT cohort_quarter,
       COUNT(*) AS cohort_size,
       SUM(CASE WHEN status = 'Active' THEN 1 ELSE 0 END) AS still_active,
       ROUND(SUM(CASE WHEN status = 'Active' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS retention_pct
FROM cohorts
GROUP BY cohort_quarter
ORDER BY cohort_quarter;

-- ------------------------------------------------------------
-- 3. Employees who are flight risks:
--    below-median performance rating AND above-median absenteeism
--    (CTEs + subqueries combined)
-- ------------------------------------------------------------
WITH perf AS (
    SELECT employee_id, AVG(rating) AS avg_rating
    FROM performance_reviews
    GROUP BY employee_id
),
absent AS (
    SELECT employee_id,
           SUM(CASE WHEN status = 'Absent' THEN 1 ELSE 0 END)::numeric / COUNT(*) AS absence_rate
    FROM attendance
    GROUP BY employee_id
)
SELECT e.employee_id, e.first_name, e.last_name, d.department_name,
       p.avg_rating, a.absence_rate
FROM employees e
JOIN departments d ON e.department_id = d.department_id
JOIN perf p ON p.employee_id = e.employee_id
JOIN absent a ON a.employee_id = e.employee_id
WHERE e.status = 'Active'
  AND p.avg_rating < (SELECT AVG(rating) FROM performance_reviews)
  AND a.absence_rate > (SELECT SUM(CASE WHEN status = 'Absent' THEN 1 ELSE 0 END)::numeric / COUNT(*) FROM attendance)
ORDER BY p.avg_rating ASC, a.absence_rate DESC;

-- ------------------------------------------------------------
-- 4. Manager span of control (direct reports per manager)
-- ------------------------------------------------------------
SELECT m.employee_id AS manager_id, m.first_name || ' ' || m.last_name AS manager_name,
       COUNT(e.employee_id) AS direct_reports
FROM employees m
JOIN employees e ON e.manager_id = m.employee_id
WHERE e.status = 'Active'
GROUP BY m.employee_id, manager_name
ORDER BY direct_reports DESC;

-- ------------------------------------------------------------
-- 5. Running (cumulative) headcount over time
--    (window function: SUM ... OVER with ORDER BY)
-- ------------------------------------------------------------
WITH hires AS (
    SELECT DATE_TRUNC('month', hire_date)::date AS month, COUNT(*) AS hires
    FROM employees
    GROUP BY DATE_TRUNC('month', hire_date)
),
exits AS (
    SELECT DATE_TRUNC('month', exit_date)::date AS month, COUNT(*) AS exits
    FROM attrition_events
    GROUP BY DATE_TRUNC('month', exit_date)
),
net AS (
    SELECT COALESCE(h.month, x.month) AS month,
           COALESCE(h.hires, 0) - COALESCE(x.exits, 0) AS net_change
    FROM hires h
    FULL OUTER JOIN exits x ON h.month = x.month
)
SELECT month,
       net_change,
       SUM(net_change) OVER (ORDER BY month) AS running_headcount
FROM net
ORDER BY month;

-- ------------------------------------------------------------
-- 6. Salary percentile within company
--    (window function: PERCENT_RANK)
-- ------------------------------------------------------------
SELECT e.employee_id, e.first_name, e.last_name, s.base_salary,
       ROUND((PERCENT_RANK() OVER (ORDER BY s.base_salary))::numeric * 100, 1) AS salary_percentile
FROM employees e
JOIN salaries s ON s.employee_id = e.employee_id AND s.end_date IS NULL
WHERE e.status = 'Active'
ORDER BY salary_percentile DESC;

-- ------------------------------------------------------------
-- 7. Month-over-month attrition rate change
--    (window function: LAG)
-- ------------------------------------------------------------
WITH monthly AS (
    SELECT DATE_TRUNC('month', exit_date)::date AS month, COUNT(*) AS exits
    FROM attrition_events
    GROUP BY DATE_TRUNC('month', exit_date)
)
SELECT month, exits,
       LAG(exits) OVER (ORDER BY month) AS prev_month_exits,
       exits - LAG(exits) OVER (ORDER BY month) AS change_vs_prev_month
FROM monthly
ORDER BY month;

-- ------------------------------------------------------------
-- 8. Employees due for a performance review
--    (no review recorded in the current period)
-- ------------------------------------------------------------
SELECT e.employee_id, e.first_name, e.last_name, d.department_name
FROM employees e
JOIN departments d ON e.department_id = d.department_id
WHERE e.status = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM performance_reviews pr
      WHERE pr.employee_id = e.employee_id
        AND pr.review_period = 'Q2-2026'
  );
