WITH CANADA_PUBS AS (
    SELECT
        FLOOR("publication_date" / 10000)          AS pub_year,                          -- extract year
        ARRAY_SIZE("inventor")                     AS inventor_cnt                       -- number of inventors
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CA'                                                         -- Canadian publications
      AND "publication_date" IS NOT NULL
      AND "inventor" IS NOT NULL
      AND ARRAY_SIZE("inventor") > 0                                                    -- at least one inventor
      AND FLOOR("publication_date" / 10000) BETWEEN 1960 AND 2020                       -- years of interest
)

SELECT
    CONCAT(bucket_start::STRING, '-', bucket_end::STRING)      AS "period",             -- 5-year interval label
    COUNT(*)                                                   AS "total_publications", -- # publications in interval
    ROUND(AVG(inventor_cnt), 4)                                AS "avg_inventors_per_patent" -- average inventors
FROM (
    SELECT
        pub_year,
        inventor_cnt,
        1960 + 5 * FLOOR((pub_year - 1960) / 5)               AS bucket_start,          -- interval start
        LEAST(1960 + 5 * FLOOR((pub_year - 1960) / 5) + 4, 2020) AS bucket_end           -- interval end (cap at 2020)
    FROM CANADA_PUBS
)
GROUP BY bucket_start, bucket_end
ORDER BY bucket_start;