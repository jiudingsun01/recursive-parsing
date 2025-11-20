WITH
/* repositories that mention “python” in their language list */
"PYTHON_REPOS" AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%python%'
),
/* all files that belong to repos which do NOT use any “python” language */
"TARGET_FILES" AS (
    SELECT f."id",
           f."repo_name",
           f."path"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES f
    WHERE f."repo_name" NOT IN (SELECT "repo_name" FROM "PYTHON_REPOS")
),
/* join those files with their contents */
"FILES_WITH_CONTENT" AS (
    SELECT tf."id",
           tf."path",
           c."content"
    FROM "TARGET_FILES" tf
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS c
      ON tf."id" = c."id"
)
/* compute total files and those that satisfy both conditions */
SELECT
    ROUND(
        SUM(
            CASE
                WHEN LOWER("path")  LIKE '%readme.md%' 
                 AND LOWER("content") LIKE '%copyright (c)%'
                THEN 1 ELSE 0 END
        )::FLOAT
        /
        COUNT(*) , 4
    ) AS "proportion_files_readme_md_with_copyright_c"
FROM "FILES_WITH_CONTENT";