WITH lines AS (
    -- Split every file’s text into individual lines
    SELECT
        f.value::string AS line
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
         LATERAL FLATTEN(INPUT => SPLIT(sc."content", '\n')) f
),

/* --------- Python: “import …” and “from … import …” ----------------- */
python_modules AS (
    SELECT
        LOWER(REGEXP_SUBSTR(line,
                            '\\bimport\\s+([A-Za-z_][A-Za-z0-9_\\.]*)',
                            1, 1, 'e', 1)) AS module_name
    FROM lines
    WHERE REGEXP_LIKE(line, '\\bimport\\s+[A-Za-z_]')
    
    UNION ALL
    
    SELECT
        LOWER(REGEXP_SUBSTR(line,
                            '\\bfrom\\s+([A-Za-z_][A-Za-z0-9_\\.]*)\\s+import',
                            1, 1, 'e', 1)) AS module_name
    FROM lines
    WHERE REGEXP_LIKE(line, '\\bfrom\\s+[A-Za-z_].*\\bimport')
),

/* --------- R: “library(package)” calls -------------------------------- */
r_modules AS (
    SELECT
        LOWER(REGEXP_SUBSTR(line,
                            '\\blibrary\\s*\\(\\s*[\'"]?([A-Za-z0-9_\\.]+)',
                            1, 1, 'e', 1)) AS module_name
    FROM lines
    WHERE REGEXP_LIKE(line, '\\blibrary\\s*\\(')
),

/* --------- Combine all discovered module names ------------------------ */
all_modules AS (
    SELECT module_name FROM python_modules WHERE module_name IS NOT NULL
    UNION ALL
    SELECT module_name FROM r_modules      WHERE module_name IS NOT NULL
)

/* --------- Aggregate usage counts and return the Top-5 --------------- */
SELECT
    module_name,
    COUNT(*) AS usage_count
FROM all_modules
GROUP BY module_name
ORDER BY usage_count DESC
LIMIT 5;