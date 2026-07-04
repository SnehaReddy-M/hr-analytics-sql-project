# Entity-Relationship Diagram

```mermaid
erDiagram
    DEPARTMENTS ||--o{ EMPLOYEES : has
    JOB_TITLES ||--o{ EMPLOYEES : has
    EMPLOYEES ||--o{ EMPLOYEES : manages
    EMPLOYEES ||--o{ SALARIES : earns
    EMPLOYEES ||--o{ ATTENDANCE : logs
    EMPLOYEES ||--o{ LEAVES : requests
    EMPLOYEES ||--o{ PERFORMANCE_REVIEWS : receives
    EMPLOYEES ||--o{ ATTRITION_EVENTS : exits_via

    DEPARTMENTS {
        int department_id PK
        string department_name
    }
    JOB_TITLES {
        int job_title_id PK
        string title_name
        string job_level
    }
    EMPLOYEES {
        int employee_id PK
        string first_name
        string last_name
        string gender
        date hire_date
        date termination_date
        int department_id FK
        int job_title_id FK
        int manager_id FK
        string status
    }
    SALARIES {
        int salary_id PK
        int employee_id FK
        numeric base_salary
        date effective_date
        date end_date
    }
    ATTENDANCE {
        int attendance_id PK
        int employee_id FK
        date work_date
        string status
        numeric hours_worked
    }
    LEAVES {
        int leave_id PK
        int employee_id FK
        string leave_type
        date start_date
        date end_date
    }
    PERFORMANCE_REVIEWS {
        int review_id PK
        int employee_id FK
        string review_period
        numeric rating
    }
    ATTRITION_EVENTS {
        int attrition_id PK
        int employee_id FK
        date exit_date
        string exit_type
        string exit_reason
    }
```

This diagram renders automatically on GitHub (Mermaid is natively supported in `.md` files).
