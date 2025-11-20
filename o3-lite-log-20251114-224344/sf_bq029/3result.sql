WITH ca_publications AS (
    SELECT
        "publication_number",
        FLOOR("publication_date" / 10000)                        AS pub_year,                 -- extract year
        COALESCE(ARRAY_SIZE("inventor"), 0)                      AS inventor_cnt              -- number of inventors
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CA'                                  -- Canada only
      AND "publication_date" IS NOT NULL
      AND ARRAY_SIZE("inventor") > 0                             -- at least one inventor
),
bucketed AS (
    SELECT
        inventor_cnt,
        1960 + 5 * FLOOR((pub_year - 1960) / 5)                  AS period_start              -- 5-year bucket start
    FROM ca_publications
    WHERE pub_year BETWEEN 1960 AND 2020                         -- limit years 1960-2020
)
SELECT
    TO_CHAR(period_start) || '-' || TO_CHAR(period_start + 4)    AS five_year_period,
    ROUND(AVG(inventor_cnt), 4)                                  AS avg_inventors_per_patent,
    COUNT(*)                                                     AS total_publications
FROM bucketed
GROUP BY period_start
ORDER BY period_start;