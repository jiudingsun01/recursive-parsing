WITH impc_targets AS (
    /* targets linked to the disease via IMPC (case–insensitive) */
    SELECT DISTINCT "targetId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEDIRECT"
    WHERE "diseaseId" = 'EFO_0000676'
      AND LOWER("datasourceId") = 'impc'
), scores AS (
    /* overall scores for those targets against the same disease */
    SELECT "targetId",
           "score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYOVERALLDIRECT"
    WHERE "diseaseId" = 'EFO_0000676'
      AND "targetId" IN (SELECT "targetId" FROM impc_targets)
), max_score AS (
    /* highest overall score among the IMPC-supported targets */
    SELECT MAX("score") AS max_score
    FROM scores
)
SELECT DISTINCT t."approvedSymbol"
FROM scores s
JOIN max_score ms
  ON s."score" = ms.max_score
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."TARGETS" t
  ON t."id" = s."targetId";