WITH canadian_pubs AS (
    SELECT
        "publication_number",
        "publication_date",
        "inventor",
        FLOOR("publication_date" / 10000) AS pub_year          -- extract year (YYYY)
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CA'                               -- only Canadian publications
      AND "publication_date" IS NOT NULL
      AND "inventor" IS NOT NULL
      AND ARRAY_SIZE("inventor") > 0                          -- keep records with ≥1 inventor
),
bucketed AS (
    SELECT
        pub_year,
        ARRAY_SIZE("inventor")            AS inventor_count,   -- number of inventors
        1960 + 5*FLOOR((pub_year - 1960)/5) AS period_start    -- 5-year bucket start
    FROM canadian_pubs
    WHERE pub_year BETWEEN 1960 AND 2020                      -- restrict to 1960-2020
)
SELECT
    period_start || '-' || (period_start + 4) AS "five_year_period",
    ROUND(AVG(inventor_count), 4)        AS "avg_inventors_per_patent",
    COUNT(*)                             AS "total_publications"
FROM bucketed
GROUP BY period_start
ORDER BY period_start;