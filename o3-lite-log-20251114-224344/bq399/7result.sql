-- 1.  Find the average crude birth-rate (indicator SP.DYN.CBRT.IN) for every
--     HIGH-INCOME country during the 1980-1989 period.
-- 2.  Within each World Bank region, keep only the country that has the
--     highest average.
-- 3.  Return the region, country name and the corresponding average birth rate.

WITH country_avg_80s AS (
    SELECT
        ind.country_code,
        cs.region,
        ind.country_name,
        AVG(ind.value) AS avg_birth_rate_80s
    FROM
        `bigquery-public-data.world_bank_wdi.indicators_data` AS ind
    JOIN
        `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON
        ind.country_code = cs.country_code
    WHERE
        ind.indicator_code = 'SP.DYN.CBRT.IN'      -- crude birth rate
        AND ind.year BETWEEN 1980 AND 1989          -- the 1980s
        AND cs.income_group = 'High income'         -- high-income economies
    GROUP BY
        ind.country_code, cs.region, ind.country_name
    HAVING
        avg_birth_rate_80s IS NOT NULL              -- keep only those with data
),

region_leaders AS (
    SELECT
        region,
        country_name,
        avg_birth_rate_80s,
        ROW_NUMBER() OVER (PARTITION BY region
                           ORDER BY avg_birth_rate_80s DESC) AS rn
    FROM
        country_avg_80s
    WHERE
        region IS NOT NULL                          -- exclude aggregates
)

SELECT
    region,
    country_name,
    ROUND(avg_birth_rate_80s, 4) AS avg_birth_rate_80s
FROM
    region_leaders
WHERE
    rn = 1                                          -- highest within each region
ORDER BY
    region;