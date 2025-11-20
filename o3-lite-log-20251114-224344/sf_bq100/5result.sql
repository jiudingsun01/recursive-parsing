WITH import_blocks AS (                                   -- 1. capture the text between “import ( … )”
    SELECT
        REGEXP_SUBSTR("content",
                      'import\\s*\\(([^)]*)\\)',          -- non-greedy, dot-all
                      1, 1, 'es', 1)           AS "imports"
    FROM   "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_CONTENTS"
    WHERE  "content" ILIKE '%import (%'
),
lines AS (                                                -- 2. split multi-line import blocks into individual lines
    SELECT
        TRIM(value) AS "line"
    FROM import_blocks,
         LATERAL FLATTEN( SPLIT("imports", '\n') )
),
pkgs AS (                                                 -- 3. extract package names that are inside double quotes
    SELECT
        REGEXP_SUBSTR("line",
                      '\"([^\\\"]+)\"',                   -- capture text within double quotes
                      1, 1, 'es', 1) AS "package"
    FROM lines
),
pkgs_clean AS (                                           -- 4. discard null extractions
    SELECT "package"
    FROM   pkgs
    WHERE  "package" IS NOT NULL
)
SELECT
    "package"          AS package_name,                   -- 5. count and list most frequent packages
    COUNT(*)           AS frequency
FROM   pkgs_clean
GROUP  BY "package"
ORDER  BY frequency DESC
LIMIT 10;