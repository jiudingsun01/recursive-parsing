WITH style_scores AS (
    /* 1.  Calculate the weighted score for every style that has at least one ranking */
    SELECT
        mp."StyleID",
        SUM(
            CASE mp."PreferenceSeq"
                WHEN 1 THEN 3   -- first-choice → 3 points
                WHEN 2 THEN 2   -- second-choice → 2 points
                WHEN 3 THEN 1   -- third-choice → 1 point
                ELSE 0
            END
        ) AS total_score
    FROM "Musical_Preferences" AS mp
    WHERE mp."PreferenceSeq" IN (1, 2, 3)
    GROUP BY mp."StyleID"
),
avg_score AS (
    /* 2.  Average of all total scores */
    SELECT AVG(total_score) AS avg_total_score
    FROM style_scores
)
SELECT
    ss."StyleID",
    ms."StyleName",
    ss.total_score,
    ABS(ss.total_score - a.avg_total_score) AS diff_from_average
FROM style_scores AS ss
CROSS JOIN avg_score AS a
LEFT JOIN "Musical_Styles" AS ms
       ON ms."StyleID" = ss."StyleID";