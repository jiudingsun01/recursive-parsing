WITH psoriatic_disease AS (
    /* Identify the exact diseaseId entry for psoriasis */
    SELECT "id"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM."DISEASES"
    WHERE LOWER("name") = 'psoriasis'
),
psoriasis_associations AS (
    /* All direct overall associations for psoriasis */
    SELECT a."targetId",
           a."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM."ASSOCIATIONBYOVERALLDIRECT" a
    JOIN psoriatic_disease d
      ON a."diseaseId" = d."id"
),
mean_score AS (
    /* Mean overall association score for psoriasis */
    SELECT AVG("score") AS "mean_psoriasis_score"
    FROM psoriasis_associations
),
closest_target AS (
    /* Compute absolute difference to mean and pick the closest target */
    SELECT pa."targetId",
           ABS(pa."score" - m."mean_psoriasis_score") AS "distance_to_mean"
    FROM psoriasis_associations pa
    CROSS JOIN mean_score m
    ORDER BY "distance_to_mean" ASC
    LIMIT 1
)
SELECT t."approvedSymbol"
FROM closest_target ct
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM."TARGETS" t
  ON t."id" = ct."targetId";