WITH all_lines AS (
    SELECT 
        FLATTENED.VALUE::TEXT AS "line"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS,
         LATERAL SPLIT_TO_TABLE("content", '\n') AS FLATTENED
), classified AS (
    SELECT
        CASE
            WHEN REGEXP_LIKE("line", '[ \t]+$') THEN 'trailing'      -- ends with space or tab
            WHEN REGEXP_LIKE("line", '^ ')       THEN 'Space'        -- starts with space
            ELSE 'Other'                                            -- all remaining lines
        END AS "category"
    FROM all_lines
)
SELECT
    "category",
    COUNT(*) AS "occurrences"
FROM classified
GROUP BY "category"
ORDER BY "category";