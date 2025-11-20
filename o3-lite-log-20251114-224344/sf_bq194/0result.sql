WITH filtered AS (
    SELECT
        "id",
        "content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE (
            LOWER("sample_path") LIKE '%.py'   OR
            LOWER("sample_path") LIKE '%.r'    OR
            LOWER("sample_path") LIKE '%.rmd'  OR
            LOWER("sample_path") LIKE '%.ipynb'
          )
      AND "content" IS NOT NULL
),
lines AS (
    SELECT
        f."id",
        TRIM(t.VALUE) AS line
    FROM filtered f,
         LATERAL SPLIT_TO_TABLE(f."content", '\n') t
),

/* -------- Extract Python "import xxx" --------------------- */
py_import AS (
    SELECT
        LOWER(SPLIT_PART(
            REGEXP_SUBSTR(LOWER(line),
                'import\\s+([a-z_][a-z0-9_]*)',
                1, 1, 'e', 1), '.', 1))                AS module
    FROM lines
    WHERE REGEXP_SUBSTR(LOWER(line),
            'import\\s+([a-z_][a-z0-9_]*)',
            1, 1, 'e', 1) IS NOT NULL
),

/* -------- Extract Python "from xxx import" ---------------- */
py_from AS (
    SELECT
        LOWER(SPLIT_PART(
            REGEXP_SUBSTR(LOWER(line),
                'from\\s+([a-z_][a-z0-9_\\.]+)\\s+import',
                1, 1, 'e', 1), '.', 1))                AS module
    FROM lines
    WHERE REGEXP_SUBSTR(LOWER(line),
            'from\\s+([a-z_][a-z0-9_\\.]+)\\s+import',
            1, 1, 'e', 1) IS NOT NULL
),

/* -------- Extract R library()/require() calls ------------- */
r_lib AS (
    SELECT
        LOWER(REGEXP_SUBSTR(LOWER(line),
            '(library|require)\\s*\\(\\s*([a-z0-9_\\.]+)',
            1, 1, 'e', 2))                            AS module
    FROM lines
    WHERE REGEXP_SUBSTR(LOWER(line),
            '(library|require)\\s*\\(\\s*([a-z0-9_\\.]+)',
            1, 1, 'e', 2) IS NOT NULL
),

/* -------- Combine all modules ----------------------------- */
all_modules AS (
    SELECT module FROM py_import
    UNION ALL
    SELECT module FROM py_from
    UNION ALL
    SELECT module FROM r_lib
),

/* -------- Count occurrences ------------------------------- */
module_counts AS (
    SELECT
        module,
        COUNT(*) AS cnt
    FROM all_modules
    WHERE module IS NOT NULL AND module <> ''
    GROUP BY module
    ORDER BY cnt DESC
)

/* -------- Return the second most frequent module ---------- */
SELECT module
FROM module_counts
ORDER BY cnt DESC
LIMIT 1 OFFSET 1;