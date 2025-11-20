WITH filtered_jobs AS (
    -- 1. Remote “Data Analyst” postings with a stated annual salary
    SELECT 
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE job_title_short = 'Data Analyst'
      AND job_work_from_home = 1
      AND salary_year_avg IS NOT NULL
),
job_skills AS (
    -- 2. Attach the skills for those filtered jobs
    SELECT 
        fj.job_id,
        fj.salary_year_avg,
        sjd.skill_id
    FROM filtered_jobs fj
    JOIN skills_job_dim sjd 
         ON fj.job_id = sjd.job_id
),
top_skills AS (
    -- 3. Find the three most frequently required skills
    SELECT 
        skill_id
    FROM job_skills
    GROUP BY skill_id
    ORDER BY COUNT(*) DESC
    LIMIT 3
),
jobs_with_top_skills AS (
    -- 4. Keep only the jobs that list at least one of the top-3 skills
    SELECT DISTINCT
        js.job_id,
        js.salary_year_avg
    FROM job_skills js
    JOIN top_skills ts 
         ON js.skill_id = ts.skill_id
)
-- 5. Overall average salary for those jobs
SELECT 
    ROUND(AVG(salary_year_avg), 4) AS average_salary_year_avg
FROM jobs_with_top_skills;