WITH relevant_jobs AS (
    SELECT 
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE 
        job_title_short = 'Data Analyst'      -- only Data Analyst roles
        AND job_work_from_home = 1            -- remote positions
        AND salary_year_avg IS NOT NULL       -- must have annual salary
),
job_skills AS (
    SELECT 
        r.job_id,
        r.salary_year_avg,
        s.skill_id
    FROM relevant_jobs r
    JOIN skills_job_dim s
        ON r.job_id = s.job_id
),
skill_frequency AS (
    SELECT 
        skill_id,
        COUNT(DISTINCT job_id) AS freq
    FROM job_skills
    GROUP BY skill_id
),
top_three_skills AS (
    SELECT 
        skill_id
    FROM skill_frequency
    ORDER BY freq DESC
    LIMIT 3
),
jobs_with_top_skills AS (
    SELECT DISTINCT
        js.job_id,
        js.salary_year_avg
    FROM job_skills js
    JOIN top_three_skills t
        ON js.skill_id = t.skill_id
)
SELECT 
    ROUND(AVG(salary_year_avg), 4) AS average_salary_top3_skills
FROM jobs_with_top_skills;