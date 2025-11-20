WITH lines AS (
    -- turn every file’s content into individual lines
    SELECT
        CASE
            WHEN REGEXP_LIKE(t.value, '[ \t]$')                THEN 'trailing'     -- ends with space or tab
            WHEN t.value LIKE ' %'                             THEN 'Space'        -- starts with space
            ELSE 'Other'
        END                                                   AS "Line_Type"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
         LATERAL SPLIT_TO_TABLE(sc."content", '\n') t          -- t.value = each line
)
SELECT 
    "Line_Type",
    COUNT(*) AS "Occurrences"
FROM lines
GROUP BY "Line_Type"
ORDER BY "Occurrences" DESC;