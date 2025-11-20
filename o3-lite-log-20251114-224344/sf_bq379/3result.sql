WITH disease AS (
    SELECT "id" AS disease_id
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM."DISEASES"
    WHERE LOWER("name") = 'psoriasis'
    LIMIT 1
),
scores AS (
    SELECT ao."targetId",
           ao."score"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM."ASSOCIATIONBYOVERALLDIRECT" ao
    JOIN disease d
      ON ao."diseaseId" = d.disease_id
),
stats AS (
    SELECT AVG("score") AS mean_score
    FROM scores
),
closest AS (
    SELECT s."targetId",
           ABS(s."score" - st.mean_score) AS diff
    FROM scores s, stats st
    ORDER BY diff
    LIMIT 1
)
SELECT t."approvedSymbol"
FROM closest c
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM."TARGETS" t
  ON t."id" = c."targetId";