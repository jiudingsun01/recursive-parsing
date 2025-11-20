WITH filtered AS (                       -- 1. keep only *.py or *.r files
    SELECT
        f."path",
        c."content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES    AS f
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS AS c
          ON c."id" = f."id"
    WHERE f."path" ILIKE '%.py'                   -- case-insensitive match
       OR f."path" ILIKE '%.r'
),                                               
lines AS (                           -- 2. split each file into individual lines
    SELECT
        CASE
            WHEN f."path" ILIKE '%.py' THEN 'python'
            ELSE 'r'
        END                                      AS language,
        t.VALUE::STRING                          AS line
    FROM filtered AS f,
         LATERAL SPLIT_TO_TABLE(f."content", '\n') AS t
),                                               
modules AS (                        -- 3. extract imported module / library name
    SELECT
        language,
        /* python:  from x import y   OR   import x */
        CASE 
            WHEN language = 'python' THEN COALESCE(
                REGEXP_SUBSTR(line, '^[[:space:]]*from[[:space:]]+([A-Za-z0-9_\\.]+)[[:space:]]+import', 1, 1, 'i', 1),
                REGEXP_SUBSTR(line, '^[[:space:]]*import[[:space:]]+([A-Za-z0-9_\\.]+)',                    1, 1, 'i', 1)
            )
            /* R:  library(x)  or  library("x")  or  library(\'x\') */
            WHEN language = 'r' THEN
                REGEXP_SUBSTR(line, 'library[[:space:]]*\\([[:space:]]*["'']?([A-Za-z0-9_\\.]+)', 1, 1, 'i', 1)
        END                                      AS module
    FROM lines
),                                               
clean AS (                          -- 4. keep valid extracted names
    SELECT
        language,
        LOWER(module) AS module
    FROM modules
    WHERE module IS NOT NULL AND module <> ''
)
-- 5. aggregate and order
SELECT
    language,
    module,
    COUNT(*) AS occurrences
FROM clean
GROUP BY language, module
ORDER BY language, occurrences DESC;