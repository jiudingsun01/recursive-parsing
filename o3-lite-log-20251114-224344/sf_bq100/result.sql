WITH imports_blocks AS (
    /* 1. Pull the text that is inside any  “import ( ... )” block                 */
    SELECT REGEXP_SUBSTR("content",
                         'import\\s*\\(([^)]*)\\)',      -- everything between ( and )
                         1,                              -- start position
                         1,                              -- first occurrence
                         's',                            -- dot matches newline
                         1)                              -- first capture group
           AS "imports_block"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "content" ILIKE '%import (%'                   -- quick pre-filter
), lines AS (
    /* 2. Split those blocks by newline to get individual import lines             */
    SELECT TRIM(value) AS "line"
    FROM imports_blocks,
         LATERAL FLATTEN(INPUT => SPLIT("imports_block", '\n'))
), packages AS (
    /* 3. From each line, pull out the package name that sits inside double quotes */
    SELECT REGEXP_SUBSTR("line",
                         '"([^"]+)"',    -- text between double quotes
                         1, 1, 's', 1)   AS "package"
    FROM lines
), counts AS (
    /* 4. Count every occurrence, ignoring null extractions                        */
    SELECT "package",
           COUNT(*) AS "freq"
    FROM packages
    WHERE "package" IS NOT NULL
    GROUP BY "package"
)
SELECT "package"   AS package_name,
       "freq"      AS appearances
FROM counts
ORDER BY "freq" DESC
LIMIT 10;