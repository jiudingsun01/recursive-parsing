WITH target_files AS (
    SELECT
        CASE
            WHEN LOWER("path") LIKE '%.py'    THEN '.py'
            WHEN LOWER("path") LIKE '%.c'     THEN '.c'
            WHEN LOWER("path") LIKE '%.ipynb' THEN '.ipynb'
            WHEN LOWER("path") LIKE '%.java'  THEN '.java'
            WHEN LOWER("path") LIKE '%.js'    THEN '.js'
        END                                                    AS file_type,
        "path"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
),
deep_files AS (
    SELECT
        file_type
    FROM target_files
    WHERE file_type IS NOT NULL
      AND (LENGTH("path") - LENGTH(REPLACE("path", '/', ''))) > 10   -- directory depth greater than 10
)
SELECT
    file_type,
    COUNT(*) AS file_count
FROM deep_files
GROUP BY file_type
ORDER BY file_count DESC
LIMIT 1;