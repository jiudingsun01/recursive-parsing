WITH repos_without_python AS (
    -- Repositories whose language list does NOT contain the substring “python”
    SELECT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE NOT LOWER("language"::string) LIKE '%python%'
),
files_in_repos AS (
    -- All files (from SAMPLE_CONTENTS) that belong to those repositories
    SELECT *
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_repo_name" IN (SELECT "repo_name" FROM repos_without_python)
),
counts AS (
    -- Count total files and those that satisfy the “readme.md” + “Copyright (c)” conditions
    SELECT
        COUNT(*)                                                  AS total_files,
        SUM(
            CASE
                WHEN LOWER("sample_path")  LIKE '%readme.md%' 
                 AND LOWER("content")      LIKE '%copyright (c)%'
                THEN 1 ELSE 0
            END
        )                                                         AS matching_files
    FROM files_in_repos
)
-- Proportion rounded to four decimal places
SELECT ROUND(matching_files / CAST(total_files AS FLOAT), 4) AS proportion
FROM counts;