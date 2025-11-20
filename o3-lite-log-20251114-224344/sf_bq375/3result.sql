WITH files AS (
    SELECT
        "path",
        LOWER("path")      AS lower_path,
        (LENGTH("path") - LENGTH(REPLACE("path", '/', ''))) AS depth
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
), filtered AS (
    SELECT
        CASE
            WHEN lower_path LIKE '%.py'    THEN '.py'
            WHEN lower_path LIKE '%.c'     THEN '.c'
            WHEN lower_path LIKE '%.ipynb' THEN '.ipynb'
            WHEN lower_path LIKE '%.java'  THEN '.java'
            WHEN lower_path LIKE '%.js'    THEN '.js'
        END AS "file_type"
    FROM files
    WHERE depth > 10
      AND (
           lower_path LIKE '%.py' 
        OR lower_path LIKE '%.c' 
        OR lower_path LIKE '%.ipynb' 
        OR lower_path LIKE '%.java' 
        OR lower_path LIKE '%.js'
      )
)
SELECT
    "file_type",
    COUNT(*) AS "file_count"
FROM filtered
GROUP BY "file_type"
ORDER BY "file_count" DESC
LIMIT 1;