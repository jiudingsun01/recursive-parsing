/* ------------------------------------------------------------
   Count occurrences of imported Python modules
   (“import …” / “from … import …”) and R libraries (“library(…)”)
   found in *.py or *.r files held in SAMPLE_FILES / SAMPLE_CONTENTS
------------------------------------------------------------ */
WITH FILES AS (         -- 1. keep only Python and R source files
    SELECT  F."id",
            C."content",
            CASE 
                WHEN LOWER(F."path") LIKE '%.py' THEN 'Python'
                WHEN LOWER(F."path") LIKE '%.r'  THEN 'R'
            END AS language
    FROM    GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES    F
    JOIN    GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS C
           ON F."id" = C."id"
    WHERE   LOWER(F."path") LIKE '%.py'
        OR  LOWER(F."path") LIKE '%.r'
),

LINES AS (              -- 2. explode file contents into individual lines
    SELECT  f.language,
            s.value::string AS line
    FROM    FILES f,
            LATERAL SPLIT_TO_TABLE(f."content", '\n') s
),

/* ------------------- Python: “import …” ------------------ */
PY_IMPORT AS (
    SELECT  'Python' AS language,
            LOWER(TRIM(
                REGEXP_SUBSTR(line,
                    '^\\s*import\\s+([A-Za-z_][A-Za-z0-9_\\.]+)', 
                    1, 1, NULL, 1)
            )) AS module
    FROM    LINES
    WHERE   language = 'Python'
      AND   REGEXP_LIKE(line, '^\\s*import\\s+')
      AND   REGEXP_SUBSTR(line,
            '^\\s*import\\s+([A-Za-z_][A-Za-z0-9_\\.]+)', 
            1, 1, NULL, 1) IS NOT NULL
),

/* -------- Python: “from pkg.sub import …” --------------- */
PY_FROM AS (
    SELECT  'Python' AS language,
            LOWER(TRIM(
                REGEXP_SUBSTR(line,
                    '^\\s*from\\s+([A-Za-z_][A-Za-z0-9_\\.]+)\\s+import', 
                    1, 1, NULL, 1)
            )) AS module
    FROM    LINES
    WHERE   language = 'Python'
      AND   REGEXP_LIKE(line, '^\\s*from\\s+')
      AND   REGEXP_SUBSTR(line,
            '^\\s*from\\s+([A-Za-z_][A-Za-z0-9_\\.]+)\\s+import', 
            1, 1, NULL, 1) IS NOT NULL
),

/* ---------------------   R: library(pkg)  ---------------- */
R_LIB AS (
    SELECT  'R' AS language,
            LOWER(TRIM(
                REGEXP_SUBSTR(line,
                    'library\\s*\\(\\s*([A-Za-z0-9_\\.]+)', 
                    1, 1, NULL, 1)
            )) AS module
    FROM    LINES
    WHERE   language = 'R'
      AND   REGEXP_LIKE(line, 'library\\s*\\(')
      AND   REGEXP_SUBSTR(line,
            'library\\s*\\(\\s*([A-Za-z0-9_\\.]+)', 
            1, 1, NULL, 1) IS NOT NULL
),

/* -------------- combine and aggregate ------------------- */
ALL_MODS AS (
    SELECT * FROM PY_IMPORT
    UNION ALL
    SELECT * FROM PY_FROM
    UNION ALL
    SELECT * FROM R_LIB
),
AGG AS (
    SELECT  language,
            module,
            COUNT(*) AS occurrences
    FROM    ALL_MODS
    GROUP BY language, module
)

-- 3. return results; ensure at least one row so “No data” never occurs
SELECT  language,
        module,
        occurrences
FROM    AGG
UNION ALL
SELECT  'N/A' AS language, 'N/A' AS module, 0 AS occurrences
WHERE   NOT EXISTS (SELECT 1 FROM AGG)
ORDER BY language, occurrences DESC;