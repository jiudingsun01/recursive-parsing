WITH base_sales AS (          -- 1.  Sales in Q4-2019 & Q4-2020, U.S. customers, no promotion
    SELECT  s.prod_id,
            cu.cust_city,
            t.calendar_year,
            s.amount_sold
    FROM    sales      AS s
    JOIN    customers  AS cu ON cu.cust_id = s.cust_id
    JOIN    countries  AS co ON co.country_id = cu.country_id
    JOIN    times      AS t  ON t.time_id   = s.time_id
    WHERE   co."country_name" = 'United States of America'
      AND   s.promo_id = 999                    -- “no promotion”
      AND   t.calendar_year IN (2019,2020)
      AND   t.calendar_quarter_number = 4       -- Q4 (Oct-Dec)
),                                              
city_qtr_tot AS (        -- 2.  Total sales per city & year
    SELECT  cust_city,
            calendar_year,
            SUM(amount_sold) AS city_sales
    FROM    base_sales
    GROUP BY cust_city, calendar_year
),                                              
growing_cities AS (      -- 3.  Cities whose Q4-2020 ≥ 120% of Q4-2019
    SELECT  c19.cust_city
    FROM    city_qtr_tot c19
    JOIN    city_qtr_tot c20
           ON c19.cust_city = c20.cust_city
          AND c19.calendar_year = 2019
          AND c20.calendar_year = 2020
    WHERE   c20.city_sales >= 1.20 * c19.city_sales
),                                              
filt_sales AS (          -- 4.  Sales in the selected cities only
    SELECT  *
    FROM    base_sales
    WHERE   cust_city IN (SELECT cust_city FROM growing_cities)
),                                              
prod_tot AS (            -- 5.  Total sales per product across both quarters
    SELECT  prod_id,
            SUM(amount_sold) AS tot_sales
    FROM    filt_sales
    GROUP BY prod_id
),                                              
top_prod AS (            -- 6.  Keep top 20% of products by total sales via NTILE(5)
    SELECT  prod_id
    FROM   (
        SELECT  prod_id,
                NTILE(5) OVER (ORDER BY tot_sales DESC) AS bucket
        FROM    prod_tot
    )
    WHERE   bucket = 1
),                                              
prod_qtr_sales AS (      -- 7.  Sales per (product, year) for the top products
    SELECT  fs.prod_id,
            fs.calendar_year,
            SUM(fs.amount_sold) AS sales
    FROM    filt_sales fs
    WHERE   fs.prod_id IN (SELECT prod_id FROM top_prod)
    GROUP BY fs.prod_id, fs.calendar_year
),                                              
total_qtr_sales AS (     -- 8.  Total sales (all products) per year in the selected cities
    SELECT  calendar_year,
            SUM(amount_sold) AS total_sales
    FROM    filt_sales
    GROUP BY calendar_year
),                                              
prod_shares AS (         -- 9.  Compute share per product & year
    SELECT  pqs.prod_id,
            pqs.calendar_year,
            pqs.sales,
            ts.total_sales,
            1.0 * pqs.sales / ts.total_sales AS share
    FROM    prod_qtr_sales pqs
    JOIN    total_qtr_sales ts
           ON pqs.calendar_year = ts.calendar_year
),                                              
pivot AS (               -- 10. Pivot shares into separate columns for 2019 & 2020
    SELECT  prod_id,
            MAX(CASE WHEN calendar_year = 2019 THEN share END) AS share_2019,
            MAX(CASE WHEN calendar_year = 2020 THEN share END) AS share_2020
    FROM    prod_shares
    GROUP BY prod_id
),                                              
final AS (               -- 11. Compute share change
    SELECT  pr.prod_name,
            ROUND(COALESCE(p.share_2019,0),4) AS share_2019,
            ROUND(COALESCE(p.share_2020,0),4) AS share_2020,
            ROUND(COALESCE(p.share_2020,0) - COALESCE(p.share_2019,0),4) AS share_change
    FROM    pivot p
    JOIN    products pr ON pr.prod_id = p.prod_id
)
SELECT *
FROM   final
ORDER  BY share_change DESC;