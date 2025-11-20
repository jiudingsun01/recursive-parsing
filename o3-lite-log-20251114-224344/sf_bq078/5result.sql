WITH impc_targets AS (
    SELECT
        "targetId"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYDATASOURCEDIRECT
    WHERE
        "diseaseId" = 'EFO_0000676'
        AND LOWER("datasourceId") = 'impc'
),
overall_scores AS (
    SELECT
        od."targetId",
        od."score"
    FROM OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.ASSOCIATIONBYOVERALLDIRECT od
    JOIN impc_targets it
        ON od."targetId" = it."targetId"
    WHERE
        od."diseaseId" = 'EFO_0000676'
),
max_score AS (
    SELECT
        MAX("score") AS "max_score"
    FROM overall_scores
)
SELECT DISTINCT
    tg."approvedSymbol"
FROM overall_scores os
JOIN max_score ms
    ON os."score" = ms."max_score"
JOIN OPEN_TARGETS_PLATFORM_2.OPEN_TARGETS_PLATFORM.TARGETS tg
    ON tg."id" = os."targetId";