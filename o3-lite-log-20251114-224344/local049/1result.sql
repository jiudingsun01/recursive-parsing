WITH unicorns AS (
    /* 1.  Identify all companies that became unicorns (valuation ≥ $1B)
           and joined between 2019-2021, together with their industry
    */
    SELECT 
        cd.company_id,
        SUBSTR(cd.date_joined, 1, 4)          AS joined_year,
        ci.industry
    FROM companies_dates       cd
    JOIN companies_funding     cf ON cf.company_id = cd.company_id
    JOIN companies_industries  ci ON ci.company_id = cd.company_id
    WHERE cf.valuation >= 1000000000
      AND SUBSTR(cd.date_joined, 1, 4) BETWEEN '2019' AND '2021'
),
/* 2.  Find the industry with the largest number of such unicorns */
top_industry AS (
    SELECT industry
    FROM unicorns
    GROUP BY industry
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
/* 3.  Count unicorns per year for that top industry */
yearly_counts AS (
    SELECT 
        u.joined_year,
        COUNT(*) AS num_unicorns
    FROM unicorns u
    JOIN top_industry ti ON ti.industry = u.industry
    GROUP BY u.joined_year
),
/* 4.  Make sure every year 2019-2021 is represented (fill missing with 0) */
all_years AS (
    SELECT '2019' AS joined_year UNION ALL
    SELECT '2020' UNION ALL
    SELECT '2021'
),
yearly_full AS (
    SELECT 
        ay.joined_year,
        COALESCE(yc.num_unicorns, 0) AS num_unicorns
    FROM all_years ay
    LEFT JOIN yearly_counts yc USING (joined_year)
)
/* 5.  Compute the average number of new unicorns per year in the top industry */
SELECT 
    AVG(num_unicorns) AS avg_new_unicorns_per_year
FROM yearly_full;