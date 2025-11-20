WITH filtered_jobs AS (
    -- Remote Data Analyst postings with a non-null annual salary
    SELECT 
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE job_title_short = 'Data Analyst'
      AND job_work_from_home = 1
      AND salary_year_avg IS NOT NULL
),
skill_counts AS (
    -- Count how often each skill appears in those postings
    SELECT 
        sj.skill_id,
        COUNT(*) AS freq
    FROM filtered_jobs fj
    JOIN skills_job_dim sj 
        ON fj.job_id = sj.job_id
    GROUP BY sj.skill_id
    ORDER BY freq DESC
    LIMIT 3              -- top 3 most frequent skills
),
jobs_with_top_skills AS (
    -- Jobs that list at least one of the top 3 skills
    SELECT DISTINCT 
        fj.job_id,
        fj.salary_year_avg
    FROM filtered_jobs fj
    JOIN skills_job_dim sj 
        ON fj.job_id = sj.job_id
    WHERE sj.skill_id IN (SELECT skill_id FROM skill_counts)
)
-- Overall average annual salary for those jobs
SELECT 
    ROUND(AVG(salary_year_avg), 4) AS overall_avg_salary
FROM jobs_with_top_skills;