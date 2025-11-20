WITH unicorns AS (   -- 1. keep only companies that became unicorns (valuation ≥ $1 B) between 2019-2021
    SELECT cf.company_id,
           ci.industry,
           strftime('%Y', cd.date_joined) AS join_year
    FROM companies_funding     AS cf
    JOIN companies_dates       AS cd ON cd.company_id = cf.company_id
    JOIN companies_industries  AS ci ON ci.company_id = cf.company_id
    WHERE cf.valuation >= 1000000000
      AND strftime('%Y', cd.date_joined) BETWEEN '2019' AND '2021'
),
industry_year_counts AS (     -- 2. count new unicorns per industry per year
    SELECT industry,
           join_year,
           COUNT(*) AS cnt
    FROM unicorns
    GROUP BY industry, join_year
),
top_industry AS (              -- 3. find the industry with the most new unicorns overall in 2019-2021
    SELECT industry
    FROM (
        SELECT industry, SUM(cnt) AS total_cnt
        FROM industry_year_counts
        GROUP BY industry
        ORDER BY total_cnt DESC
        LIMIT 1
    )
),
years AS (                     -- 4. explicit list of the 3 target years to ensure zero-count years are included
    SELECT '2019' AS year UNION ALL
    SELECT '2020' UNION ALL
    SELECT '2021'
),
top_industry_counts AS (       -- 5. counts per year for the top industry (zeros where absent)
    SELECT y.year,
           COALESCE(iyc.cnt, 0) AS cnt
    FROM years y
    LEFT JOIN industry_year_counts iyc
           ON iyc.join_year = y.year
          AND iyc.industry  = (SELECT industry FROM top_industry)
)
-- 6. average number of new unicorns per year (2019-2021) in the top industry
SELECT ROUND(AVG(cnt), 4) AS average_new_unicorns_per_year
FROM   top_industry_counts;