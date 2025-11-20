WITH filtered_jobs AS (
    -- 1. Data Analyst postings that are remote and list an annual salary
    SELECT 
        job_id, 
        salary_year_avg
    FROM job_postings_fact
    WHERE job_title_short = 'Data Analyst'
      AND job_work_from_home = 1
      AND salary_year_avg IS NOT NULL
),
skill_counts AS (
    -- 2. Count how often each skill appears in those postings
    SELECT 
        sj.skill_id,
        COUNT(*) AS freq
    FROM filtered_jobs fj
    JOIN skills_job_dim sj 
        ON fj.job_id = sj.job_id
    GROUP BY sj.skill_id
    ORDER BY freq DESC
    LIMIT 3           -- keep only the three most-requested skills
),
jobs_with_top_skills AS (
    -- 3. All distinct postings that require any of the top three skills
    SELECT DISTINCT 
        fj.job_id,
        fj.salary_year_avg
    FROM filtered_jobs fj
    JOIN skills_job_dim sj 
        ON fj.job_id = sj.job_id
    WHERE sj.skill_id IN (SELECT skill_id FROM skill_counts)
)
-- 4. Overall average salary among those postings
SELECT 
    ROUND(AVG(salary_year_avg), 4) AS avg_salary
FROM jobs_with_top_skills;