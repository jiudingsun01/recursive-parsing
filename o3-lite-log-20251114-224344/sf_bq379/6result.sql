WITH psoriasis AS (
    SELECT "id" AS disease_id
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.DISEASES
    WHERE LOWER("name") = 'psoriasis'
),
ps_scores AS (
    SELECT a."targetId",
           a."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT a
    JOIN psoriasis p
      ON a."diseaseId" = p.disease_id
),
mean_val AS (
    SELECT AVG("score") AS mean_score
    FROM ps_scores
),
diffs AS (
    SELECT s."targetId",
           s."score",
           ABS(s."score" - m.mean_score) AS diff_to_mean
    FROM ps_scores s
    CROSS JOIN mean_val m
)
SELECT t."approvedSymbol"
FROM diffs d
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON t."id" = d."targetId"
ORDER BY d.diff_to_mean ASC, t."approvedSymbol"
LIMIT 1;