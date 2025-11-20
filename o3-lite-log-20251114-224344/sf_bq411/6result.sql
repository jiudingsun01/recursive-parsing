SELECT
    "refresh_date",
    "week",
    "term",
    "rank"
FROM
    GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_TERMS
WHERE
    "week" BETWEEN DATE '2024-09-01' AND DATE '2024-09-14'   -- weeks in the requested range
    AND "rank" IN (1, 2, 3)                                   -- top-3 ranks only
ORDER BY
    "refresh_date" DESC,                                      -- newest refresh_date first
    "rank" ASC;                                               -- rank 1, then 2, then 3