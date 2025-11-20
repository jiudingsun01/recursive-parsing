WITH "impc_targets" AS (
    SELECT DISTINCT
           "targetId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEDIRECT"
    WHERE "datasourceId" = 'impc'
      AND "diseaseId"  = 'EFO_0000676'
),
"scored_targets" AS (
    SELECT
           o."targetId",
           o."score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYOVERALLDIRECT" o
    JOIN "impc_targets" it
      ON o."targetId" = it."targetId"
    WHERE o."diseaseId" = 'EFO_0000676'
),
"top_score" AS (
    SELECT MAX("score") AS max_score
    FROM "scored_targets"
)
SELECT DISTINCT
       t."approvedSymbol"
FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."TARGETS" t
JOIN "scored_targets" s
  ON t."id" = s."targetId"
JOIN "top_score" ts
  ON s."score" = ts.max_score;