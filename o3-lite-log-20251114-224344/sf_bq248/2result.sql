WITH "NON_PYTHON_REPOS" AS (
    -- Repositories whose language list does NOT mention “python”
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS VARCHAR)) NOT LIKE '%python%'
),
"FILES_IN_SCOPE" AS (
    -- All files that belong to those repositories
    SELECT  c.*
    FROM    GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS  c
    JOIN    "NON_PYTHON_REPOS"                        r
           ON c."sample_repo_name" = r."repo_name"
),
"COUNTS" AS (
    SELECT
        COUNT(*)                                                     AS "total_files",
        SUM(
            CASE
                WHEN LOWER(c."sample_path") LIKE '%readme.md%' 
                 AND LOWER(c."content")     LIKE '%copyright (c)%'
                THEN 1 ELSE 0
            END
        )                                                            AS "matched_files"
    FROM "FILES_IN_SCOPE" c
)
SELECT
    CASE 
        WHEN "total_files" = 0 THEN NULL
        ELSE ROUND("matched_files"::DECIMAL / "total_files", 4)
    END AS "proportion"
FROM "COUNTS";