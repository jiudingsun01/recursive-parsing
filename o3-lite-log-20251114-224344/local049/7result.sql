WITH unicorns AS (
    /* 1.  All companies that reached unicorn status (valuation >= 1B) */
    SELECT
        cf.company_id,
        cf.valuation,
        cd.date_joined,
        CAST(substr(cd.date_joined, 1, 4) AS INTEGER)      AS joined_year,
        ci.industry
    FROM companies_funding     AS cf
    JOIN companies_dates       AS cd ON cd.company_id = cf.company_id
    JOIN companies_industries  AS ci ON ci.company_id = cf.company_id
    WHERE cf.valuation >= 1000000000
),
yrs_2019_2021 AS (
    /* 2.  Keep only unicorns that appeared from 2019-2021 */
    SELECT *
    FROM unicorns
    WHERE joined_year BETWEEN 2019 AND 2021
),
industry_totals AS (
    /* 3.  Find the industry with the highest number of unicorns */
    SELECT
        industry,
        COUNT(DISTINCT company_id) AS unicorn_cnt
    FROM yrs_2019_2021
    GROUP BY industry
    ORDER BY unicorn_cnt DESC
    LIMIT 1
),
top_industry_unicorns AS (
    /* 4.  Keep unicorns only from the top industry */
    SELECT y.*
    FROM yrs_2019_2021 y
    JOIN industry_totals it ON it.industry = y.industry
),
per_year_counts AS (
    /* 5.  Count those unicorns per year (2019, 2020, 2021) */
    SELECT
        joined_year,
        COUNT(DISTINCT company_id) AS new_unicorns
    FROM top_industry_unicorns
    GROUP BY joined_year
)
/* 6.  Average number of new unicorns per year in the top industry */
SELECT
    AVG(new_unicorns) AS avg_new_unicorns_per_year
FROM per_year_counts;