WITH ca_publications AS (
    /* 1.  Select Canadian patent publications within 1960-2020
          and determine publication year & inventor count         */
    SELECT
        "publication_number",
        FLOOR("publication_date" / 10000)           AS pub_year,          -- YYYYMMDD ➜ YYYY
        ARRAY_SIZE("inventor")                      AS inventor_count
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'CA'
      AND "publication_date" BETWEEN 19600101 AND 20201231
),
ca_publications_valid AS (
    /* 2.  Keep only records that have at least one inventor and
          assign each to a 5-year bucket starting from 1960            */
    SELECT
        *,
        (FLOOR( (pub_year - 1960) / 5 ) * 5 + 1960) AS bucket_start      -- e.g. 1960, 1965, …
    FROM ca_publications
    WHERE inventor_count IS NOT NULL
      AND inventor_count > 0
      AND pub_year BETWEEN 1960 AND 2020
)
SELECT
    CONCAT(bucket_start, '-', bucket_start + 4)     AS "period",         -- e.g. '1960-1964'
    COUNT(*)                                        AS "total_publications",
    ROUND(AVG(inventor_count), 4)                   AS "avg_inventors_per_patent"
FROM ca_publications_valid
GROUP BY bucket_start
ORDER BY bucket_start;