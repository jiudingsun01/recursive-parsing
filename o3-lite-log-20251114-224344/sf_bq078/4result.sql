WITH filtered AS (
    SELECT 
        "targetId",
        "score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."ASSOCIATIONBYDATASOURCEDIRECT"
    WHERE 
        "diseaseId" = 'EFO_0000676'
        AND LOWER("datasourceId") = 'impc'
),
max_score AS (
    SELECT MAX("score") AS max_score
    FROM filtered
)
SELECT DISTINCT
    tgt."approvedSymbol"
FROM filtered f
JOIN max_score ms
    ON f."score" = ms.max_score
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM."TARGETS" tgt
    ON tgt."id" = f."targetId";