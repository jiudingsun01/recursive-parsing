WITH ca_pubs AS (
    SELECT
        "publication_number",
        ARRAY_SIZE("inventor")                AS inventor_count,      -- number of inventors
        FLOOR("publication_date" / 10000)     AS pub_year             -- extract publication year
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CA'
          AND "publication_date" IS NOT NULL
          AND "inventor" IS NOT NULL
), ca_pubs_filtered AS (
    SELECT
        *,
        1960 + 5 * FLOOR((pub_year - 1960) / 5) AS start_year         -- 5-year bucket start
    FROM ca_pubs
    WHERE pub_year BETWEEN 1960 AND 2020
          AND inventor_count > 0                                       -- at least one inventor
)
SELECT
    TO_VARCHAR(start_year) || '-' || TO_VARCHAR(start_year + 4) AS period,
    COUNT(DISTINCT "publication_number")                           AS total_publications,
    ROUND(AVG(inventor_count), 4)                                  AS avg_inventors_per_patent
FROM ca_pubs_filtered
GROUP BY start_year
ORDER BY start_year;