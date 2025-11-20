WITH depth_calc AS (
    SELECT 
        LOWER("path")                                              AS path_lower,
        REGEXP_COUNT("path", '/')                                  AS slash_cnt
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
), typed_files AS (
    SELECT 
        CASE
            WHEN path_lower LIKE '%.py'    THEN '.py'
            WHEN path_lower LIKE '%.c'     THEN '.c'
            WHEN path_lower LIKE '%.ipynb' THEN '.ipynb'
            WHEN path_lower LIKE '%.java'  THEN '.java'
            WHEN path_lower LIKE '%.js'    THEN '.js'
        END                                                      AS file_type
    FROM depth_calc
    WHERE slash_cnt > 10           -- directory depth greater than 10
)
SELECT 
    file_type, 
    COUNT(*) AS file_count
FROM typed_files
WHERE file_type IS NOT NULL
GROUP BY file_type
ORDER BY file_count DESC
LIMIT 1;