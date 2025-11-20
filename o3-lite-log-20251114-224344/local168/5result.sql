WITH data_analyst_remote_salary AS (
    -- 1.  Remote “Data Analyst” postings with a stated annual salary
    SELECT
        job_id,
        salary_year_avg
    FROM job_postings_fact
    WHERE LOWER(job_title_short) = 'data analyst'
      AND salary_year_avg IS NOT NULL
      AND job_work_from_home = 1
),
skills_frequency AS (
    -- 2.  Count how often each skill appears in those postings
    SELECT
        sjd.skill_id,
        COUNT(*) AS freq
    FROM data_analyst_remote_salary AS dars
    JOIN skills_job_dim AS sjd
          ON dars.job_id = sjd.job_id
    GROUP BY sjd.skill_id
    ORDER BY freq DESC
    LIMIT 3                 -- 3.  Keep only the top-3 most frequent skills
),
postings_with_top_skills AS (
    -- 4.  All distinct postings that include at least one of the top-3 skills
    SELECT DISTINCT
        dars.job_id,
        dars.salary_year_avg
    FROM data_analyst_remote_salary AS dars
    JOIN skills_job_dim         AS sjd ON dars.job_id = sjd.job_id
    JOIN skills_frequency       AS sf  ON sjd.skill_id = sf.skill_id
)
-- 5.  Final overall average salary (rounded to four decimals)
SELECT ROUND(AVG(salary_year_avg), 4) AS average_salary_year
FROM   postings_with_top_skills;