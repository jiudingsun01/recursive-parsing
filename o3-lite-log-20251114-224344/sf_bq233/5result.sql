/* extract imported Python modules and R libraries (if present);
   if none are found, return a single informative row            */

WITH src AS (   /* 1. join FILES with CONTENTS, keep only .py / .r files */
    SELECT
        f."path"                      AS file_path,
        CASE
            WHEN LOWER(f."path") LIKE '%.py' THEN 'Python'
            ELSE 'R'
        END                           AS language,
        c."content"                   AS content
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_FILES"     f
    JOIN GITHUB_REPOS.GITHUB_REPOS."SAMPLE_CONTENTS"  c
      ON f."id" = c."id"
    WHERE LOWER(f."path") LIKE '%.py'
       OR LOWER(f."path") LIKE '%.r'
),
lines AS (      /* 2. split each file into individual lines */
    SELECT
        language,
        fl.value::STRING AS line
    FROM src,
         LATERAL FLATTEN( INPUT => SPLIT(content, '\n') ) fl
),

/* 3a. Python: plain "import ..." (handle multiple comma-separated modules) */
py_import AS (
    SELECT
        'Python' AS language,
        LOWER( SPLIT_PART( REGEXP_REPLACE(TRIM(mod_raw), '\\s+as\\s+.*$', ''), '.', 1 ) ) AS module
    FROM (
        SELECT REGEXP_REPLACE(
                   REGEXP_SUBSTR(line, '^\\s*import\\s+(.+)', 1, 1, 'e', 1),
                   '#.*$', ''
               ) AS mod_list
        FROM lines
        WHERE language = 'Python'
          AND REGEXP_LIKE(line, '^\\s*import\\s+')
    ) t,
    LATERAL FLATTEN( INPUT => SPLIT(mod_list, ',') ) f(mod_raw)
    WHERE mod_list IS NOT NULL
),

/* 3b. Python: "from pkg.sub import ..." */
py_from AS (
    SELECT
        'Python' AS language,
        LOWER( SPLIT_PART(mod_raw, '.', 1) ) AS module
    FROM (
        SELECT REGEXP_SUBSTR(line,
                             '^\\s*from\\s+([A-Za-z0-9_\\.]+)\\s+import',
                             1, 1, 'e', 1) AS mod_raw
        FROM lines
        WHERE language = 'Python'
          AND REGEXP_LIKE(line, '^\\s*from\\s+[A-Za-z0-9_\\.]+\\s+import')
    ) t
    WHERE mod_raw IS NOT NULL
),

/* 3c. R: "library(pkg)" */
r_lib AS (
    SELECT
        'R' AS language,
        LOWER(mod_raw) AS module
    FROM (
        SELECT REGEXP_SUBSTR(line,
                             '^\\s*library\\s*\\(\\s*([A-Za-z0-9_\\.]+)',
                             1, 1, 'e', 1) AS mod_raw
        FROM lines
        WHERE language = 'R'
          AND REGEXP_LIKE(line, '^\\s*library\\s*\\(')
    ) t
    WHERE mod_raw IS NOT NULL
),

/* 4. union all found modules */
all_mods AS (
    SELECT * FROM py_import
    UNION ALL
    SELECT * FROM py_from
    UNION ALL
    SELECT * FROM r_lib
),

/* 5. aggregate counts */
results AS (
    SELECT
        language,
        module,
        COUNT(*) AS occurrences
    FROM all_mods
    WHERE module <> ''
    GROUP BY language, module
)

SELECT *
FROM results

/* 6. fallback row if no modules were found */
UNION ALL
SELECT 'None' AS language,
       'No modules found' AS module,
       0 AS occurrences
WHERE NOT EXISTS (SELECT 1 FROM results)

ORDER BY language, occurrences DESC;