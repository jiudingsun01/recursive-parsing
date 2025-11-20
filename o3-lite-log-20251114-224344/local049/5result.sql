WITH unicorns AS (
    SELECT 
        cf."company_id",
        ci."industry",
        CAST(strftime('%Y', cd."date_joined") AS INTEGER) AS join_year
    FROM "companies_funding"     AS cf
    JOIN "companies_dates"       AS cd ON cf."company_id" = cd."company_id"
    JOIN "companies_industries"  AS ci ON cf."company_id" = ci."company_id"
    WHERE cf."valuation" >= 1000000000                -- unicorn threshold
      AND cd."date_joined" >= '2019-01-01'            -- only 2019-2021
      AND cd."date_joined" <  '2022-01-01'
),
industry_totals AS (                               -- total new unicorns per industry
    SELECT 
        "industry",
        COUNT(*) AS total_unicorns
    FROM unicorns
    GROUP BY "industry"
),
top_industry AS (                                  -- industry with the most new unicorns
    SELECT "industry"
    FROM industry_totals
    ORDER BY total_unicorns DESC
    LIMIT 1
),
yearly_counts AS (                                 -- yearly counts for the top industry
    SELECT 
        u."industry",
        u.join_year,
        COUNT(*) AS yearly_unicorns
    FROM unicorns u
    JOIN top_industry t ON u."industry" = t."industry"
    GROUP BY u.join_year, u."industry"
)
-- average number of new unicorns per year (2019-2021) in the top industry
SELECT 
    "industry",
    ROUND(SUM(yearly_unicorns) * 1.0 / 3, 4) AS avg_new_unicorns_per_year
FROM yearly_counts
GROUP BY "industry";