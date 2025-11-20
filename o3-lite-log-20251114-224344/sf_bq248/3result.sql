WITH python_repos AS (
    /* Repositories that list any language containing the substring "python" (case–insensitive) */
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(TO_VARCHAR("language")) LIKE '%python%'
),
all_files AS (
    /* All files that belong to repos NOT using a Python-named language */
    SELECT *
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_repo_name" NOT IN (SELECT "repo_name" FROM python_repos)
),
num_den AS (
    /* Numerator: files whose paths include "readme.md" and whose content contains "Copyright (c)".
       Denominator: all files from the qualifying repositories. */
    SELECT
        COUNT(*)                                                   AS total_files,
        COUNT_IF(
            LOWER("sample_path") LIKE '%readme.md%' AND
            LOWER("content")     LIKE '%copyright (c)%'
        )                                                          AS matched_files
    FROM all_files
)
SELECT
    ROUND(matched_files / NULLIF(total_files,0), 4) AS proportion
FROM num_den;