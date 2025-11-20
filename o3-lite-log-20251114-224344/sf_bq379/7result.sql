WITH psoriasis AS (
    SELECT "id"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.DISEASES
    WHERE LOWER("name") = 'psoriasis'
    LIMIT 1
),
psoriasis_scores AS (
    SELECT a."targetId",
           a."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT a
    JOIN psoriasis p
      ON a."diseaseId" = p."id"
),
mean_val AS (
    SELECT AVG("score") AS mean_score
    FROM psoriasis_scores
)
SELECT t."approvedSymbol"
FROM psoriasis_scores ps
CROSS JOIN mean_val mv
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON t."id" = ps."targetId"
ORDER BY ABS(ps."score" - mv.mean_score) ASC
LIMIT 1;