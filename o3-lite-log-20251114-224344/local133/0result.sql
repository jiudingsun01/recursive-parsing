WITH style_scores AS (
    /* 1.  Calculate the total weighted score for every style that received at least one ranking. */
    SELECT
        mp."StyleID",
        ms."StyleName",
        SUM(
            CASE mp."PreferenceSeq"
                 WHEN 1 THEN 3      -- 1st-choice → 3 points
                 WHEN 2 THEN 2      -- 2nd-choice → 2 points
                 WHEN 3 THEN 1      -- 3rd-choice → 1 point
                 ELSE 0
            END
        ) AS total_weighted_score
    FROM "Musical_Preferences" AS mp
    JOIN "Musical_Styles"      AS ms ON ms."StyleID" = mp."StyleID"
    GROUP BY mp."StyleID"
),
avg_score AS (
    /* 2.  Compute the average of those total weighted scores. */
    SELECT AVG(total_weighted_score) AS avg_total_weighted_score
    FROM   style_scores
)
SELECT
    s."StyleID",
    s."StyleName",
    s.total_weighted_score,
    /* 3.  Absolute difference between each style’s score and the average. */
    ABS(s.total_weighted_score - a.avg_total_weighted_score) AS abs_difference_from_avg
FROM style_scores AS s
CROSS JOIN avg_score AS a    -- gives every row access to the average
ORDER BY s.total_weighted_score DESC, s."StyleID";