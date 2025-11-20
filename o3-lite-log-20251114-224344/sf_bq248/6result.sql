WITH python_repos AS (                 -- repos that use a language whose name contains "python"
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%python%'
),
files_in_target_repos AS (             -- files belonging to repos NOT in python_repos
    SELECT *
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
    LEFT JOIN python_repos pr
           ON sc."sample_repo_name" = pr."repo_name"
    WHERE pr."repo_name" IS NULL
)
SELECT
    ROUND(
        SUM(
            CASE
                WHEN LOWER("sample_path") LIKE '%readme.md%' 
                     AND "content" ILIKE '%copyright (c)%'
                THEN 1 ELSE 0
            END
        )::FLOAT
        / NULLIF(COUNT(*), 0),
        4
    ) AS proportion
FROM files_in_target_repos;