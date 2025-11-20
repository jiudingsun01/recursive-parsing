WITH ca_pubs AS (
    SELECT
        "publication_number",
        "publication_date",
        ARRAY_SIZE("inventor")                                         AS inventor_count,
        TO_NUMBER(SUBSTR(TO_VARCHAR("publication_date"), 1, 4))        AS pub_year
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"        = 'CA'
      AND "publication_date"   BETWEEN 19600101 AND 20201231
      AND "inventor"           IS NOT NULL
      AND ARRAY_SIZE("inventor") > 0
), bucketed AS (
    SELECT
        inventor_count,
        1960 + 5 * FLOOR((pub_year - 1960) / 5) AS start_year
    FROM ca_pubs
    WHERE pub_year BETWEEN 1960 AND 2020
)
SELECT
    TO_VARCHAR(start_year) || '-' || TO_VARCHAR(start_year + 4) AS period,
    COUNT(*)                                                    AS total_publications,
    ROUND(AVG(inventor_count), 4)                               AS avg_inventors_per_patent
FROM bucketed
GROUP BY start_year
ORDER BY start_year;