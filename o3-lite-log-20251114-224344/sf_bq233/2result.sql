WITH code_files AS (     /* collect text files that end with .py or .r */
    SELECT
        CASE
            WHEN LOWER("sample_path") LIKE '%.py' THEN 'Python'
            WHEN LOWER("sample_path") LIKE '%.r'  THEN 'R'
        END                     AS language,
        "content"               AS content
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_CONTENTS"
    WHERE (LOWER("sample_path") LIKE '%.py' OR LOWER("sample_path") LIKE '%.r')
          AND ("binary" IS NULL OR "binary" = FALSE)
),
lines AS (               /* split each file’s content into lines */
    SELECT
        language,
        TRIM(f.value::string) AS line
    FROM code_files,
         LATERAL FLATTEN(input => SPLIT(content, '\n')) f
),
extracted AS (           /* extract module / library names from relevant lines */
    SELECT
        language,
        CASE
            WHEN language = 'Python' THEN LOWER(
                 COALESCE(
                     REGEXP_SUBSTR(line,
                        '^[[:space:]]*import[[:space:]]+([A-Za-z_][A-Za-z0-9_]*)',
                        1, 1, 'i', 1),
                     REGEXP_SUBSTR(line,
                        '^[[:space:]]*from[[:space:]]+([A-Za-z_][A-Za-z0-9_\\.]+)[[:space:]]+import',
                        1, 1, 'i', 1)
                 )
             )
            WHEN language = 'R' THEN LOWER(
                 REGEXP_SUBSTR(line,
                    'library\\([[:space:]]*["'']?([A-Za-z0-9._]+)',
                    1, 1, 'i', 1)
             )
        END AS module
    FROM lines
    WHERE (language = 'Python'
              AND REGEXP_LIKE(line, '^[[:space:]]*(import|from)[[:space:]]', 'i'))
       OR (language = 'R'
              AND REGEXP_LIKE(line, 'library\\(', 'i'))
),
module_counts AS (       /* count occurrences */
    SELECT
        language,
        module,
        COUNT(*) AS occurrences
    FROM extracted
    WHERE module IS NOT NULL AND module <> ''
    GROUP BY language, module
),
result AS (              /* ensure at least one row is returned */
    SELECT * FROM module_counts
    UNION ALL
    SELECT 'N/A' AS language, 'N/A' AS module, 0 AS occurrences
    WHERE NOT EXISTS (SELECT 1 FROM module_counts)
)
SELECT
    language,
    module,
    occurrences
FROM result
ORDER BY
    language,
    occurrences DESC;