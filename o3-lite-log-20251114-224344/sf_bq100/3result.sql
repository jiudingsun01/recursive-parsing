WITH import_blocks AS (
    -- 1. Pull the text that is inside every “import ( … )” block
    SELECT
        REGEXP_SUBSTR("content",
                      'import\\s*\\(([^)]*)\\)',   -- text inside the parentheses
                      1,                           -- start position
                      1,                           -- 1st occurrence
                      'es',                        -- s = dot matches newline, e = return sub-expr
                      1)                           -- return the first capturing group
            AS block
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
),
import_lines AS (
    -- 2. Split each block into separate lines
    SELECT
        TRIM(value) AS line
    FROM import_blocks,
         LATERAL SPLIT_TO_TABLE(block, '\n')
),
packages AS (
    -- 3. Grab the package name that appears inside double quotes on each line
    SELECT
        REGEXP_SUBSTR(line,
                      '"([^"]+)"',   -- capture text inside the quotes
                      1,
                      1,
                      'e',
                      1) AS package
    FROM import_lines
)
-- 4. Count, filter NULLs, order, and return the top 10
SELECT
    package,
    COUNT(*) AS frequency
FROM packages
WHERE package IS NOT NULL
GROUP BY package
ORDER BY frequency DESC
LIMIT 10;