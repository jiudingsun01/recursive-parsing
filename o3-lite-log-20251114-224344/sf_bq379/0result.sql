WITH psoriasis_disease AS (
    SELECT "id"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.DISEASES
    WHERE LOWER("name") = 'psoriasis'
    LIMIT 1
),
psoriasis_assoc AS (
    SELECT a."targetId",
           a."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT a
    JOIN psoriasis_disease d
      ON a."diseaseId" = d."id"
),
mean_score AS (
    SELECT AVG("score") AS mean_val
    FROM psoriasis_assoc
),
closest_target AS (
    SELECT
        pa."targetId",
        pa."score",
        ABS(pa."score" - m.mean_val) AS diff_to_mean
    FROM psoriasis_assoc pa
    CROSS JOIN mean_score m
    ORDER BY diff_to_mean ASC
    LIMIT 1
)
SELECT t."approvedSymbol"
FROM closest_target ct
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON t."id" = ct."targetId";