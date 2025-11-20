WITH impc_targets AS (
    SELECT 
        "targetId",
        "diseaseId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEDIRECT"
    WHERE UPPER("datasourceId") = 'IMPC'
      AND "diseaseId" = 'EFO_0000676'
),
scored AS (
    SELECT 
        od."targetId",
        od."score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYOVERALLDIRECT" od
    JOIN impc_targets it
      ON od."targetId" = it."targetId"
     AND od."diseaseId" = it."diseaseId"
),
max_score AS (
    SELECT MAX("score") AS max_score
    FROM scored
)
SELECT DISTINCT 
    t."approvedSymbol"
FROM scored s
JOIN max_score m
  ON s."score" = m.max_score
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."TARGETS" t
  ON t."id" = s."targetId";