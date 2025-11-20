WITH ca_patents AS (
    SELECT
        "publication_number",
        ARRAY_SIZE("inventor") AS inventor_cnt,
        /* extract the publication year from YYYYMMDD integer */
        FLOOR("publication_date" / 10000) AS pub_year
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE 
        "country_code" = 'CA'
        AND "publication_date" BETWEEN 19600101 AND 20201231
        AND "inventor" IS NOT NULL
), inventor_filtered AS (
    /* keep only publications that list at least one inventor */
    SELECT
        "publication_number",
        inventor_cnt,
        pub_year,
        /* determine 5-year period start (1960, 1965, …) */
        1960 + FLOOR((pub_year - 1960) / 5) * 5 AS period_start
    FROM ca_patents
    WHERE inventor_cnt > 0
)
SELECT
    CONCAT(period_start::STRING, '-', (period_start + 4)::STRING)      AS period,
    ROUND(AVG(inventor_cnt), 4)                                        AS avg_inventors_per_patent,
    COUNT("publication_number")                                        AS total_publications
FROM inventor_filtered
GROUP BY period_start
ORDER BY period_start;