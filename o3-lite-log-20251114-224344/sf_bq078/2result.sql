WITH "impc_targets" AS (
    SELECT DISTINCT "targetId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYDATASOURCEDIRECT
    WHERE "diseaseId" = 'EFO_0000676'
      AND LOWER("datasourceId") = 'impc'
    
    UNION
    
    SELECT DISTINCT "targetId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYDATASOURCEINDIRECT
    WHERE "diseaseId" = 'EFO_0000676'
      AND LOWER("datasourceId") = 'impc'
),
"scored_targets" AS (
    SELECT o."targetId",
           o."score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYOVERALLDIRECT o
    JOIN "impc_targets" i
      ON i."targetId" = o."targetId"
    WHERE o."diseaseId" = 'EFO_0000676'
),
"max_score" AS (
    SELECT MAX("score") AS "max_score"
    FROM "scored_targets"
)
SELECT t."approvedSymbol"
FROM "scored_targets" s
JOIN "max_score" m
  ON s."score" = m."max_score"
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.TARGETS t
  ON t."id" = s."targetId"
ORDER BY t."approvedSymbol";