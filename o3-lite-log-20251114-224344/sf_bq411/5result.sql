SELECT
    "refresh_date",
    "week",
    "term",
    "rank",
    "score",
    "dma_id",
    "dma_name"
FROM
    "GOOGLE_TRENDS"."GOOGLE_TRENDS"."TOP_TERMS"
WHERE
    "week" BETWEEN DATE '2024-09-01' AND DATE '2024-09-14'   -- limit to the requested period
    AND "rank" IN (1, 2, 3)                                   -- keep only the top-three ranks
ORDER BY
    "refresh_date" DESC,                                      -- most-recent refresh first
    "rank" ASC;                                               -- rank 1, 2, then 3