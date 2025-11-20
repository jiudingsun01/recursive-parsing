WITH candidate_jobs AS (
    -- 1. Remote “Data Analyst” postings with a stated annual salary
    SELECT
        jp.job_id,
        jp.salary_year_avg
    FROM job_postings_fact AS jp
    WHERE LOWER(jp.job_title_short) = 'data analyst'
      AND jp.job_work_from_home = 1
      AND jp.salary_year_avg IS NOT NULL
),
skill_frequency AS (
    -- 2. Count how many of those postings ask for each skill
    SELECT
        sj.skill_id,
        COUNT(DISTINCT cj.job_id) AS freq
    FROM candidate_jobs AS cj
    JOIN skills_job_dim AS sj
        ON cj.job_id = sj.job_id
    GROUP BY sj.skill_id
),
top_three_skills AS (
    -- 3. Keep the three most frequently requested skills
    SELECT skill_id
    FROM skill_frequency
    ORDER BY freq DESC
    LIMIT 3
),
jobs_with_top_skills AS (
    -- 4. Jobs that require at least one of those top-3 skills
    SELECT DISTINCT
        cj.job_id,
        cj.salary_year_avg
    FROM candidate_jobs AS cj
    JOIN skills_job_dim AS sj
        ON cj.job_id = sj.job_id
    WHERE sj.skill_id IN (SELECT skill_id FROM top_three_skills)
)
-- 5. Final overall average salary
SELECT
    ROUND(AVG(salary_year_avg), 4) AS overall_avg_salary
FROM jobs_with_top_skills;