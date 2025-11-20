WITH data_analyst_remote AS (
    SELECT 
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE job_title_short = 'Data Analyst'          -- specifically Data Analyst roles
      AND salary_year_avg IS NOT NULL              -- require a non-null annual salary
      AND job_work_from_home = 1                   -- remote (work-from-home) positions
),

skill_frequency AS (
    SELECT 
        sjd.skill_id,
        COUNT(*) AS freq
    FROM data_analyst_remote dar
    JOIN skills_job_dim sjd
      ON dar.job_id = sjd.job_id
    GROUP BY sjd.skill_id
),

top_three_skills AS (
    SELECT 
        skill_id
    FROM skill_frequency
    ORDER BY freq DESC
    LIMIT 3                                         -- the three most frequently demanded skills
),

jobs_with_top_skills AS (
    SELECT DISTINCT
        dar.job_id,
        dar.salary_year_avg
    FROM data_analyst_remote dar
    JOIN skills_job_dim sjd
      ON dar.job_id = sjd.job_id
    JOIN top_three_skills tts
      ON sjd.skill_id = tts.skill_id
)

SELECT 
    ROUND(AVG(salary_year_avg), 4) AS overall_avg_salary
FROM jobs_with_top_skills;