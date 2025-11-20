WITH file_lines AS (   -- split Python & R files into individual lines
    SELECT
        sc."sample_path",
        l.value::string AS line
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
         LATERAL FLATTEN(input => SPLIT(sc."content", '\n')) l
    WHERE  LOWER(sc."sample_path") LIKE '%.py'
        OR LOWER(sc."sample_path") LIKE '%.r'
),
modules AS (           -- extract module / package names
    /* Python:  import <module> ... */
    SELECT LOWER(REGEXP_SUBSTR(line,
                               '\\bimport\\s+([A-Za-z0-9_\\.]+)',
                               1, 1, 'i', 1)) AS module
    FROM   file_lines
    WHERE  LOWER("sample_path") LIKE '%.py'
      AND  REGEXP_SUBSTR(line,
                         '\\bimport\\s+([A-Za-z0-9_\\.]+)',
                         1, 1, 'i', 1) IS NOT NULL

    UNION ALL

    /* Python:  from <module> import ... */
    SELECT LOWER(REGEXP_SUBSTR(line,
                               '\\bfrom\\s+([A-Za-z0-9_\\.]+)\\s+import',
                               1, 1, 'i', 1)) AS module
    FROM   file_lines
    WHERE  LOWER("sample_path") LIKE '%.py'
      AND  REGEXP_SUBSTR(line,
                         '\\bfrom\\s+([A-Za-z0-9_\\.]+)\\s+import',
                         1, 1, 'i', 1) IS NOT NULL

    UNION ALL

    /* R:  library(package) / library("package") / library('package') */
    SELECT LOWER(REGEXP_SUBSTR(line,
                               $$library\s*\(\s*['"]?([A-Za-z0-9_.]+)$$,
                               1, 1, 'i', 1)) AS module
    FROM   file_lines
    WHERE  LOWER("sample_path") LIKE '%.r'
      AND  REGEXP_SUBSTR(line,
                         $$library\s*\(\s*['"]?([A-Za-z0-9_.]+)$$,
                         1, 1, 'i', 1) IS NOT NULL
),
cleaned AS (           -- keep only non-null results
    SELECT module
    FROM   modules
    WHERE  module IS NOT NULL
)
SELECT
    module AS "MODULE_NAME",
    COUNT(*) AS "USAGE_COUNT"
FROM   cleaned
GROUP  BY module
ORDER  BY "USAGE_COUNT" DESC
LIMIT 5;