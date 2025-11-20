WITH disease_impc AS (
    SELECT 
        "targetId",
        "score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYDATASOURCEDIRECT
    WHERE "diseaseId" = 'EFO_0000676'
      AND LOWER("datasourceId") = 'impc'
), 
max_score AS (
    SELECT MAX("score") AS max_score
    FROM disease_impc
)
SELECT DISTINCT
       tgt."approvedSymbol"
FROM disease_impc di
JOIN max_score ms
  ON di."score" = ms.max_score
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.TARGETS tgt
  ON tgt."id" = di."targetId";