WITH
-- 1. unicorn companies
unicorns AS (
    SELECT company_id
    FROM companies_funding
    WHERE valuation >= 1000000000          -- ≥ $1B = unicorn
),
-- 2. their join year (2019-2021 only)
unicorn_years AS (
    SELECT 
        u.company_id,
        CAST(substr(cd.date_joined,1,4) AS INTEGER) AS join_year
    FROM unicorns u
    JOIN companies_dates cd
          ON cd.company_id = u.company_id
    WHERE join_year BETWEEN 2019 AND 2021
),
-- 3. add industry and count per industry/year
industry_year_counts AS (
    SELECT
        ci.industry,
        uy.join_year,
        COUNT(*) AS num_unicorns
    FROM unicorn_years uy
    JOIN companies_industries ci
          ON ci.company_id = uy.company_id
    GROUP BY ci.industry, uy.join_year
),
-- 4. total (2019-2021) per industry; pick top industry
top_industry AS (
    SELECT industry
    FROM (
        SELECT industry, SUM(num_unicorns) AS total_unicorns
        FROM industry_year_counts
        GROUP BY industry
        ORDER BY total_unicorns DESC
        LIMIT 1
    )
),
-- 5. ensure we have a row for every year 2019-2021 (fill missing with 0)
years AS (
    SELECT 2019 AS yr UNION ALL
    SELECT 2020 UNION ALL
    SELECT 2021
),
top_industry_years AS (
    SELECT 
        y.yr AS year,
        COALESCE(iyc.num_unicorns, 0) AS num_unicorns
    FROM years y
    LEFT JOIN industry_year_counts iyc
           ON iyc.join_year = y.yr
          AND iyc.industry = (SELECT industry FROM top_industry)
)
-- 6. average number of new unicorns per year in the top industry
SELECT 
    (SELECT industry FROM top_industry)                    AS industry,
    ROUND(AVG(num_unicorns), 4)                            AS avg_new_unicorns_per_year
FROM top_industry_years;