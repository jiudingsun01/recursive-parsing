WITH psoriatic_scores AS (
    SELECT 
        "targetId",
        "score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT
    WHERE "diseaseId" = 'EFO_0000676'         -- psoriasis
),
mean_val AS (
    SELECT AVG("score") AS mean_score
    FROM psoriatic_scores
),
ranked_targets AS (
    SELECT 
        p."targetId",
        p."score",
        m.mean_score,
        ABS(p."score" - m.mean_score) AS diff_from_mean
    FROM psoriatic_scores p
    CROSS JOIN mean_val m
),
closest_target AS (
    SELECT *
    FROM ranked_targets
    ORDER BY diff_from_mean ASC, "targetId" ASC
    LIMIT 1
)
SELECT 
    t."approvedSymbol"
FROM closest_target ct
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON t."id" = ct."targetId";