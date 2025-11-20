WITH python_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%python%'
),
eligible_files AS (
    SELECT *
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_repo_name" NOT IN (SELECT "repo_name" FROM python_repos)
),
file_stats AS (
    SELECT
        COUNT(*) AS total_files,
        SUM(
            CASE
                WHEN LOWER("sample_path") LIKE '%readme.md%' 
                     AND LOWER("content") LIKE '%copyright (c)%'
                THEN 1 ELSE 0
            END
        ) AS matching_files
    FROM eligible_files
)
SELECT ROUND(matching_files / total_files::FLOAT, 4) AS proportion
FROM file_stats;