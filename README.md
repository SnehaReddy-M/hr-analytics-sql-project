# HR Analytics Dashboard — SQL Backend

A complete, portfolio-ready SQL backend that powers an HR analytics dashboard: employee lifecycle tracking, attrition analysis, compensation benchmarking, attendance, and performance — built entirely in PostgreSQL with a normalized schema, a realistic synthetic dataset, reusable KPI views, and advanced analytical queries.

## Overview

This project simulates a real company's HR data warehouse and answers the questions an HR/People Analytics team actually asks:

- What's our current headcount, by department?
- What's our attrition rate, and is it trending up or down?
- Are we paying equitably across departments and levels?
- Who's a flight risk (low performance + high absenteeism)?
- How well do we retain each hiring cohort over time?

## Tech Stack

- **Database:** PostgreSQL 13+
- **Concepts used:** normalized relational schema, foreign keys, indexes, views, CTEs, window functions (`RANK`, `PERCENT_RANK`, `LAG`, cumulative `SUM`), correlated subqueries, `generate_series` for synthetic data generation

## Entity-Relationship Diagram

See [`docs/ER_diagram.md`](docs/ER_diagram.md) for the full Mermaid diagram (renders automatically on GitHub). Core entities: `departments`, `job_titles`, `employees`, `salaries`, `attendance`, `leaves`, `performance_reviews`, `attrition_events`.

## Project Structure

```
hr-analytics-sql-project/
├── README.md
├── LICENSE
├── .gitignore
├── schema/
│   └── 01_schema.sql          # Table definitions, constraints, indexes
├── data/
│   └── 02_seed_data.sql       # ~150 synthetic employees + full history
├── queries/
│   ├── 03_dashboard_views.sql     # 11 reusable KPI views (dashboard widgets)
│   └── 04_advanced_analytics.sql  # Window functions, CTEs, cohort analysis
└── docs/
    └── ER_diagram.md          # Mermaid ER diagram
```

## Setup

```bash
# 1. Create a database
createdb hr_analytics

# 2. Run the scripts in order
psql -d hr_analytics -f schema/01_schema.sql
psql -d hr_analytics -f data/02_seed_data.sql
psql -d hr_analytics -f queries/03_dashboard_views.sql

# 3. Query any view
psql -d hr_analytics -c "SELECT * FROM vw_headcount_by_department;"

# 4. Run the advanced analytics file interactively
psql -d hr_analytics -f queries/04_advanced_analytics.sql
```

No external tools or seed scripts required — the entire dataset (150 employees, salaries, ~90 days of attendance, leave requests, performance reviews, and attrition events) is generated with pure SQL using `generate_series` and `random()`.

## Dashboard KPI Views

| View | Purpose |
|---|---|
| `vw_headcount_by_department` | Current active headcount per department |
| `vw_hiring_trend` | New hires per month |
| `vw_attrition_trend` | Monthly exits and attrition rate |
| `vw_attrition_rate_12mo` | Rolling 12-month company-wide attrition rate |
| `vw_avg_tenure_by_department` | Average tenure (years) by department |
| `vw_gender_diversity` | Gender split by department |
| `vw_salary_by_department` | Avg/min/max salary by department and job level |
| `vw_absenteeism_rate` | Absenteeism rate by department (last 30 days) |
| `vw_avg_performance_by_department` | Average performance rating by department/period |
| `vw_current_on_leave` | Employees currently on approved leave |
| `vw_top_exit_reasons` | Most common voluntary exit reasons |

## Advanced Analytics Highlights

`queries/04_advanced_analytics.sql` includes queries designed to demonstrate SQL depth in interviews:

1. **Salary ranking within department** — `RANK() OVER (PARTITION BY ...)`
2. **Hiring cohort retention** — % of each quarterly cohort still employed
3. **Flight-risk identification** — CTEs joined against company-wide averages via subqueries
4. **Manager span of control** — self-join on `employees.manager_id`
5. **Running headcount over time** — cumulative `SUM() OVER (ORDER BY ...)`
6. **Salary percentile** — `PERCENT_RANK()`
7. **Month-over-month attrition change** — `LAG()`
8. **Employees missing a review** — `NOT EXISTS` correlated subquery

## Sample Insight

```sql
SELECT * FROM vw_attrition_rate_12mo;
```
Returns the rolling 12-month attrition rate as a single, dashboard-ready number — the kind of metric that would sit at the top of an executive HR scorecard.

## How to Present This Project

**Resume bullet point (pick one, tailor to your role):**
- *"Designed and built a normalized PostgreSQL schema and 15+ analytical SQL queries/views to power an HR analytics dashboard, covering headcount, attrition, compensation, and performance metrics."*
- *"Wrote advanced SQL (window functions, CTEs, cohort analysis) to identify attrition drivers and flight-risk employees from a synthetic 150-employee dataset."*

**In interviews**, be ready to walk through:
- Why the schema is normalized the way it is (e.g., `salaries` as a separate table with `effective_date`/`end_date` to preserve salary history rather than overwriting it)
- The difference between the dashboard views (simple, reusable, one metric each) and the advanced queries (composed, one-off, deeper analysis)
- How you'd extend this to a real BI tool (Power BI / Tableau / Metabase can connect directly to the views)

## Possible Extensions

- Connect to a BI tool (Metabase, Power BI, Tableau) via the views for a visual dashboard
- Add a `promotions` table to track internal mobility
- Add role-based views (e.g., managers only see their own team's data)
- Containerize with Docker + `docker-compose` for one-command setup

## License

MIT — see [LICENSE](LICENSE).
