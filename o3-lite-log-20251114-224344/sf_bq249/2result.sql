WITH file_counts AS (
    SELECT
        /* Count lines whose last character before the EOL is a space or tab */
        REGEXP_COUNT("content", '[ \t]+$', 1, 'm')                                           AS trailing_cnt,

        /* Count lines whose first character is a space */
        REGEXP_COUNT("content", '^ ', 1, 'm')                                                AS space_cnt,

        /* Total number of lines in the file = number of newline characters + 1 */
        (REGEXP_COUNT("content", '\n') + 1)                                                  AS total_lines
    FROM "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_CONTENTS"
),
totals AS (
    SELECT
        SUM(trailing_cnt)                                            AS trailing_total,
        SUM(space_cnt)                                               AS space_total,
        SUM(total_lines) - SUM(trailing_cnt) - SUM(space_cnt)        AS other_total
    FROM file_counts
)
SELECT 'trailing' AS "LINE_TYPE", trailing_total AS "TOTAL_OCCURRENCES" FROM totals
UNION ALL
SELECT 'Space'    AS "LINE_TYPE", space_total    AS "TOTAL_OCCURRENCES" FROM totals
UNION ALL
SELECT 'Other'    AS "LINE_TYPE", other_total    AS "TOTAL_OCCURRENCES" FROM totals
ORDER BY "LINE_TYPE";