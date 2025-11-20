WITH all_lines AS (
    SELECT
        CASE
            /* 1. Line ends with at least one blank (space or tab) */
            WHEN REGEXP_LIKE(line, '[ \t]+$') THEN 'trailing'
            /* 2. Line starts with a space (regular space only) */
            WHEN REGEXP_LIKE(line, '^ ') THEN 'Space'
            /* 3. Any other line */
            ELSE 'Other'
        END AS line_type
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
         LATERAL FLATTEN(input => SPLIT(sc."content", '\n')) f(line)
)
SELECT
    line_type,
    COUNT(*) AS total_occurrences
FROM all_lines
GROUP BY line_type
ORDER BY line_type;