WITH
    all_lines AS (
        SELECT
            f.value::string AS line_text
        FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
             LATERAL FLATTEN(input => SPLIT(sc."content", '\n')) f
    ),
    categorized AS (
        SELECT
            CASE
                WHEN REGEXP_LIKE(line_text, '[ \t]$')            THEN 'trailing'   -- ends with a blank (space or tab)
                WHEN REGEXP_LIKE(line_text, '^ ')                THEN 'Space'      -- starts with a space
                ELSE 'Other'                                                     -- all remaining lines
            END AS line_type
        FROM all_lines
    )
SELECT
    line_type,
    COUNT(*) AS occurrence_count
FROM categorized
GROUP BY line_type
ORDER BY line_type;