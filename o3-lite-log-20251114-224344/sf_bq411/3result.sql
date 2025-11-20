SELECT
    "refresh_date",
    "week",
    "term",
    "rank"
FROM
    "GOOGLE_TRENDS"."GOOGLE_TRENDS"."TOP_TERMS"
WHERE
    "week" BETWEEN '2024-09-01' AND '2024-09-14'   -- weeks covering the desired date range
    AND "rank" IN (1, 2, 3)                        -- top-three ranks
ORDER BY
    "refresh_date" DESC,
    "rank";