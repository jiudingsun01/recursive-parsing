WITH import_blocks AS (     -- 1. pull out everything that sits inside “import ( … )”
    SELECT
        REGEXP_SUBSTR("content",
                      'import[ \\t\\r\\n]*\\(([^)]*)\\)',
                      1, 1, 'e', 1)                          AS block
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE  "content" ILIKE '%import (%'
),
import_lines AS (           -- 2. split multi-line blocks into individual lines
    SELECT
        TRIM(value) AS line
    FROM   import_blocks,
           LATERAL FLATTEN( INPUT => SPLIT(block, '\n') )
    WHERE  block IS NOT NULL
),
packages AS (               -- 3. extract the text that is between double quotes
    SELECT
        REGEXP_SUBSTR(line, '"([^"]+)"', 1, 1, 'e', 1) AS package
    FROM   import_lines
),
clean_packages AS (         -- 4. remove nulls / empties
    SELECT package
    FROM   packages
    WHERE  package IS NOT NULL
      AND  package <> ''
)
-- 5. count occurrences and return the 10 most frequent packages
SELECT
    package,
    COUNT(*) AS frequency
FROM   clean_packages
GROUP  BY package
ORDER  BY frequency DESC
LIMIT 10;