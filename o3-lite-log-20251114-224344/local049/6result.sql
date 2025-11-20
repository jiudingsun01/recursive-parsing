WITH unicorns AS (
    -- 1.  All companies valued at ≥ $1B
    SELECT company_id
    FROM companies_funding
    WHERE valuation >= 1000000000
),
dated_unicorns AS (
    -- 2.  Keep those that became unicorns in 2019-2021
    SELECT u.company_id,
           substr(cd.date_joined,1,4) AS joined_year
    FROM unicorns u
    JOIN companies_dates cd
          ON cd.company_id = u.company_id
    WHERE joined_year BETWEEN '2019' AND '2021'
),
industry_unicorns AS (
    -- 3.  Attach industry information
    SELECT du.company_id,
           du.joined_year,
           ci.industry
    FROM dated_unicorns du
    JOIN companies_industries ci
          ON ci.company_id = du.company_id
),
top_industry AS (
    -- 4.  Find the industry with the most 2019-2021 unicorns
    SELECT industry
    FROM industry_unicorns
    GROUP BY industry
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
top_industry_yearly AS (
    -- 5.  Count new unicorns per year for that industry
    SELECT joined_year,
           COUNT(*) AS cnt
    FROM industry_unicorns
    WHERE industry IN (SELECT industry FROM top_industry)
    GROUP BY joined_year
),
years AS (
    -- 6.  Ensure we have all three years, filling missing with 0
    SELECT '2019' AS yr UNION ALL
    SELECT '2020'         UNION ALL
    SELECT '2021'
),
yearly_counts AS (
    SELECT y.yr,
           COALESCE(ti.cnt,0) AS unicorns_in_year
    FROM years y
    LEFT JOIN top_industry_yearly ti
           ON ti.joined_year = y.yr
)
-- 7.  Average number of new unicorns per year in the top industry
SELECT ROUND(AVG(unicorns_in_year),4) AS average_new_unicorns_per_year
FROM yearly_counts;