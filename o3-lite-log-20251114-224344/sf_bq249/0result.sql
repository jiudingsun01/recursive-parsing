WITH lines AS (
    SELECT
        CASE
            WHEN REGEXP_LIKE(f.value::STRING, '\\s$') THEN 'trailing'       -- line ends with whitespace
            WHEN LEFT(f.value::STRING, 1) = ' '     THEN 'Space'           -- line starts with a space
            ELSE 'Other'                                                    -- all other lines
        END AS line_type
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc,
         LATERAL FLATTEN(INPUT => SPLIT(sc."content"::STRING, '\n')) f
    WHERE sc."content" IS NOT NULL
)
SELECT
    line_type AS "LINE_TYPE",
    COUNT(*)  AS "TOTAL_OCCURRENCES"
FROM lines
GROUP BY line_type
ORDER BY line_type;