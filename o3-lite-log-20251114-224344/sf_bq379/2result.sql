WITH disease_id AS (
    SELECT "id"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.DISEASES
    WHERE LOWER("name") = 'psoriasis'
),
psoriasis_scores AS (
    SELECT 
        a."targetId",
        a."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.ASSOCIATIONBYOVERALLDIRECT a
    JOIN disease_id d
      ON a."diseaseId" = d."id"
),
mean_score AS (
    SELECT AVG("score") AS "mean_score"
    FROM psoriasis_scores
),
score_diff AS (
    SELECT 
        p."targetId",
        p."score",
        m."mean_score",
        ABS(p."score" - m."mean_score") AS "diff"
    FROM psoriasis_scores p
    CROSS JOIN mean_score m
),
closest_target AS (
    SELECT "targetId"
    FROM score_diff
    QUALIFY "diff" = MIN("diff") OVER ()
)
SELECT 
    t."approvedSymbol"
FROM closest_target c
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.TARGETS t
  ON t."id" = c."targetId";