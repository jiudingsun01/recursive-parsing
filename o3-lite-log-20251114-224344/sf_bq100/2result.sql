WITH import_blocks AS (                       -- 1. keep only the code between “import ( … )”
    SELECT
        REGEXP_SUBSTR("content",
                      'import\\s*\\(([^)]*)\\)',         -- capture everything inside the parenthesis
                      1, 1, 'is', 1)      AS inside
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE  "content" ILIKE '%import (%'                 -- quick pre-filter
),
import_lines AS (                          -- 2. split every multi-line import into separate lines
    SELECT
        TRIM(value)  AS line
    FROM   import_blocks,
           LATERAL SPLIT_TO_TABLE(inside, '\n')         -- returns one row per line
    WHERE  inside IS NOT NULL
),
packages AS (                              -- 3. pull out the package name that sits in double quotes
    SELECT
        TRIM(REGEXP_REPLACE(line,
                            '^.*"([^"]+)".*$',          -- keep only what is between the first pair of quotes
                            '\\1')) AS package_name
    FROM   import_lines
    WHERE  REGEXP_LIKE(line, '"[^"]+"')                 -- keep lines that actually contain a quoted import
)
SELECT
    package_name,
    COUNT(*) AS frequency                               -- 4. count how often every package appears
FROM   packages
WHERE  package_name IS NOT NULL
GROUP  BY package_name
ORDER  BY frequency DESC                                -- 5. most-used packages first
LIMIT  10;                                              -- 6. top-10 only