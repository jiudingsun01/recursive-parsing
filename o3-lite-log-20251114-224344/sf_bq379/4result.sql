WITH psoriasis_ids AS (
    SELECT "id"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.DISEASES
    WHERE LOWER("name") = 'psoriasis'
),
psoriasis_scores AS (
    SELECT ad."targetId",
           ad."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT ad
    JOIN psoriasis_ids d
      ON ad."diseaseId" = d."id"
),
mean_score AS (
    SELECT AVG("score") AS avg_score
    FROM psoriasis_scores
),
diffs AS (
    SELECT ps."targetId",
           ps."score",
           ABS(ps."score" - ms.avg_score) AS diff_to_mean
    FROM psoriasis_scores ps
    CROSS JOIN mean_score ms
)
SELECT t."approvedSymbol"
FROM diffs d
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON d."targetId" = t."id"
ORDER BY d.diff_to_mean
LIMIT 1;