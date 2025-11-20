WITH remote_data_analyst AS (
    -- 1. Data-Analyst postings that are remote and have a yearly salary
    SELECT 
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE job_title_short = 'Data Analyst'
      AND job_work_from_home = 1
      AND salary_year_avg IS NOT NULL
),
skill_freq AS (
    -- 2. Count how often each skill appears in those postings
    SELECT 
        sjd.skill_id,
        COUNT(DISTINCT rda.job_id) AS cnt
    FROM remote_data_analyst rda
    JOIN skills_job_dim sjd ON rda.job_id = sjd.job_id
    GROUP BY sjd.skill_id
    ORDER BY cnt DESC
    LIMIT 3            -- 3. Top three most frequent skills
),
top_skill_jobs AS (
    -- 4. Jobs that require any of the top three skills
    SELECT DISTINCT 
        rda.job_id,
        rda.salary_year_avg
    FROM remote_data_analyst rda
    JOIN skills_job_dim sjd 
      ON rda.job_id = sjd.job_id
    WHERE sjd.skill_id IN (SELECT skill_id FROM skill_freq)
)
-- 5. Overall average salary across those jobs
SELECT 
    ROUND(AVG(salary_year_avg), 4) AS overall_avg_salary
FROM top_skill_jobs;