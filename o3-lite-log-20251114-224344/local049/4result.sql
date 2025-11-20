WITH new_unicorns AS (
    /* 1.  All companies that reached unicorn status (valuation >= $1B) 
           and joined between 2019-2021, together with their industry
    */
    SELECT
        ci.industry,
        CAST(SUBSTR(cd.date_joined,1,4) AS INTEGER) AS join_year
    FROM companies_funding       cf
    JOIN companies_dates         cd ON cf.company_id = cd.company_id
    JOIN companies_industries    ci ON cf.company_id = ci.company_id
    WHERE cf.valuation >= 1000000000
      AND CAST(SUBSTR(cd.date_joined,1,4) AS INTEGER) BETWEEN 2019 AND 2021
),
/* 2.  Determine the industry with the most such unicorns */
top_industry AS (
    SELECT industry
    FROM new_unicorns
    GROUP BY industry
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
/* 3.  Ensure every year 2019-2021 appears even if the count is zero */
years AS (
    SELECT 2019 AS yr UNION ALL
    SELECT 2020 UNION ALL
    SELECT 2021
),
/* 4.  Count new unicorns per year for the top industry */
year_counts AS (
    SELECT
        y.yr,
        COALESCE(COUNT(nu.industry),0) AS cnt
    FROM years y
    LEFT JOIN new_unicorns nu
           ON nu.join_year = y.yr
          AND nu.industry  = (SELECT industry FROM top_industry)
    GROUP BY y.yr
)
/* 5.  Average number of new unicorns per year (2019-2021) 
       in that top industry */
SELECT
    (SELECT industry FROM top_industry)                         AS industry,
    ROUND( (SUM(cnt) * 1.0) / 3, 4 )                           AS avg_new_unicorns_per_year
FROM year_counts;