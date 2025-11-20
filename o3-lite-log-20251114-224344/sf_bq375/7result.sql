WITH FILES_WITH_DEEP_PATHS AS (
    SELECT
        CASE
            WHEN LOWER("path") LIKE '%.py'    THEN 'Python (.py)'
            WHEN LOWER("path") LIKE '%.c'     THEN 'C (.c)'
            WHEN LOWER("path") LIKE '%.ipynb' THEN 'Jupyter Notebook (.ipynb)'
            WHEN LOWER("path") LIKE '%.java'  THEN 'Java (.java)'
            WHEN LOWER("path") LIKE '%.js'    THEN 'JavaScript (.js)'
        END AS FILE_TYPE
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
    WHERE REGEXP_COUNT("path", '/') > 10          -- directory depth > 10
      AND (
            LOWER("path") LIKE '%.py' OR
            LOWER("path") LIKE '%.c' OR
            LOWER("path") LIKE '%.ipynb' OR
            LOWER("path") LIKE '%.java' OR
            LOWER("path") LIKE '%.js'
          )
)
SELECT FILE_TYPE,
       COUNT(*) AS FILE_COUNT
FROM FILES_WITH_DEEP_PATHS
GROUP BY FILE_TYPE
ORDER BY FILE_COUNT DESC
LIMIT 1;