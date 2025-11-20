WITH "PER_FILE" AS (
    SELECT
        /* count of lines whose last non-newline character is a space or tab */
        REGEXP_COUNT("content", '[ \t]+$', 1, 'm')                         AS "TRAILING_CNT",
        
        /* count of lines that start with a space (multiline mode) */
        REGEXP_COUNT("content", '^ ', 1, 'm')                              AS "SPACE_START_CNT",
        
        /* lines that both start with a space and end with space/tab (to avoid double-counting) */
        REGEXP_COUNT("content", '^ .*[ \t]+$', 1, 'm')                     AS "SPACE_AND_TRAIL_CNT",
        
        /* total number of lines in the file */
        REGEXP_COUNT("content", '\\n') + 1                                 AS "TOTAL_LINES"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
),
"AGG" AS (
    SELECT
        SUM("TRAILING_CNT")                                  AS "TRAILING",
        SUM("SPACE_START_CNT" - "SPACE_AND_TRAIL_CNT")       AS "SPACE_ONLY",
        SUM("TOTAL_LINES"
            - "TRAILING_CNT"
            - ("SPACE_START_CNT" - "SPACE_AND_TRAIL_CNT"))   AS "OTHER"
    FROM "PER_FILE"
)
SELECT 'trailing' AS "LINE_TYPE", "TRAILING"   AS "TOTAL_OCCURRENCES" FROM "AGG"
UNION ALL
SELECT 'Space',     "SPACE_ONLY"               FROM "AGG"
UNION ALL
SELECT 'Other',     "OTHER"                    FROM "AGG"
ORDER BY "LINE_TYPE";