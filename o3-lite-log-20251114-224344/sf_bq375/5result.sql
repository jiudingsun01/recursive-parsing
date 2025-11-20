SELECT 
    "ext"      AS "file_type",
    "file_cnt" AS "file_count"
FROM (
    SELECT
        CASE
            WHEN LOWER("path") LIKE '%.py'    THEN '.py'
            WHEN LOWER("path") LIKE '%.c'     THEN '.c'
            WHEN LOWER("path") LIKE '%.ipynb' THEN '.ipynb'
            WHEN LOWER("path") LIKE '%.java'  THEN '.java'
            WHEN LOWER("path") LIKE '%.js'    THEN '.js'
        END                               AS "ext",
        COUNT(*)                          AS "file_cnt"
    FROM "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_FILES"
    WHERE (
            LOWER("path") LIKE '%.py' 
         OR LOWER("path") LIKE '%.c'
         OR LOWER("path") LIKE '%.ipynb'
         OR LOWER("path") LIKE '%.java'
         OR LOWER("path") LIKE '%.js'
          )
      -- directory depth is the number of "/" characters; require > 10
      AND (LENGTH("path") - LENGTH(REPLACE("path", '/', ''))) > 10
    GROUP BY "ext"
) 
ORDER BY "file_cnt" DESC
LIMIT 1;