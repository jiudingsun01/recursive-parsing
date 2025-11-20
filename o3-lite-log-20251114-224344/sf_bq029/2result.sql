WITH ca_publications AS (
    SELECT
        "publication_number",
        "publication_date",
        ARRAY_SIZE("inventor")                  AS inventor_count
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"      = 'CA'                          -- only Canadian publications
      AND "publication_date" >= 19600101                      -- from 1960-01-01
      AND "publication_date" <= 20201231                      -- up to 2020-12-31
      AND ARRAY_SIZE("inventor") > 0                          -- at least one inventor listed
),
periodized AS (
    SELECT
        *,
        FLOOR( (FLOOR("publication_date" / 10000) - 1960) / 5 ) AS period_idx   -- 0 for 1960-1964, 1 for 1965-1969, …
    FROM ca_publications
)
SELECT
    CONCAT( (1960 + period_idx * 5)::STRING, '-', (1960 + period_idx * 5 + 4)::STRING ) AS five_year_period,
    COUNT(*)                                                     AS total_publications,
    ROUND(AVG(inventor_count), 4)                                AS avg_inventors_per_patent
FROM periodized
GROUP BY period_idx
ORDER BY period_idx;