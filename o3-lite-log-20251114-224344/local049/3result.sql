WITH filtered AS (
    /* 1.  Keep only unicorns that appeared between 2019-2021
          and attach their industry                          */
    SELECT
        ci.industry,
        substr(cd.date_joined,1,4) AS year
    FROM companies_dates        cd
    JOIN companies_industries   ci USING (company_id)
    WHERE substr(cd.date_joined,1,10) BETWEEN '2019-01-01' AND '2021-12-31'
),
industry_year_counts AS (
    /* 2.  Count new unicorns per industry per year           */
    SELECT
        industry,
        year,
        COUNT(*) AS num_companies
    FROM filtered
    GROUP BY industry, year
),
industry_total AS (
    /* 3.  Find the “top” industry (most unicorns 2019-2021)  */
    SELECT
        industry
    FROM industry_year_counts
    GROUP BY industry
    ORDER BY SUM(num_companies) DESC
    LIMIT 1
),
top_industry_years AS (
    /* 4.  Ensure we have an entry for every year 2019-2021,
           filling in 0 where the industry had none           */
    SELECT
        y.year,
        COALESCE(iyc.num_companies,0) AS num_companies
    FROM (SELECT '2019' AS year UNION ALL SELECT '2020' UNION ALL SELECT '2021') y
    LEFT JOIN industry_year_counts iyc
           ON iyc.year = y.year
          AND iyc.industry = (SELECT industry FROM industry_total)
)
/* 5.  Average number of new unicorns per year in the top industry */
SELECT
    AVG(num_companies) AS avg_new_unicorns_per_year
FROM top_industry_years;