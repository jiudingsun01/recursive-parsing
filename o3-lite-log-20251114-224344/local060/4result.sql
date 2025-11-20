WITH usa_customers AS (
    SELECT c.cust_id,
           c.cust_city
    FROM customers AS c
    JOIN countries  AS co
          ON c.country_id = co.country_id
    WHERE co.country_name LIKE 'United States%'      -- U.S. customers only
),
q4_sales AS (                                         -- Q4 2019 & 2020, no–promotion sales
    SELECT s.prod_id,
           s.cust_id,
           s.amount_sold,
           t.calendar_year,
           t.calendar_quarter_number,
           uc.cust_city
    FROM   sales  AS s
    JOIN   usa_customers AS uc  ON s.cust_id = uc.cust_id
    JOIN   times  AS t          ON s.time_id = t.time_id
    WHERE  s.promo_id              = 999            -- “no promotion”
      AND  t.calendar_quarter_number = 4            -- Q4
      AND  t.calendar_year IN (2019, 2020)
),
city_year_sales AS (                                 -- totals per city & year
    SELECT cust_city,
           calendar_year,
           SUM(amount_sold) AS city_sales
    FROM   q4_sales
    GROUP  BY cust_city, calendar_year
),
rising_cities AS (                                   -- cities whose sales rose ≥20 %
    SELECT s2019.cust_city
    FROM   city_year_sales AS s2019
    JOIN   city_year_sales AS s2020
           ON s2019.cust_city  = s2020.cust_city
          AND s2019.calendar_year = 2019
          AND s2020.calendar_year = 2020
    WHERE  s2020.city_sales >= 1.2 * s2019.city_sales
),
filtered_sales AS (                                  -- keep only sales from those cities
    SELECT q.*
    FROM   q4_sales AS q
    WHERE  q.cust_city IN (SELECT cust_city FROM rising_cities)
),
product_overall_sales AS (                           -- product totals across both years
    SELECT prod_id,
           SUM(amount_sold) AS prod_sales
    FROM   filtered_sales
    GROUP  BY prod_id
),
ranked_products AS (                                 -- rank and count products
    SELECT prod_id,
           prod_sales,
           ROW_NUMBER() OVER (ORDER BY prod_sales DESC)      AS rn,
           COUNT(*)    OVER ()                              AS cnt
    FROM   product_overall_sales
),
top_products AS (                                    -- top 20 % products
    SELECT prod_id
    FROM   ranked_products
    WHERE  rn <= cnt * 0.20
),
product_quarter_sales AS (                           -- sales of the top products per year
    SELECT fs.prod_id,
           fs.calendar_year,
           SUM(fs.amount_sold) AS sales
    FROM   filtered_sales AS fs
    WHERE  fs.prod_id IN (SELECT prod_id FROM top_products)
    GROUP  BY fs.prod_id, fs.calendar_year
),
quarters_total AS (                                  -- total sales (all prods) per year
    SELECT calendar_year,
           SUM(amount_sold) AS total_sales
    FROM   filtered_sales
    GROUP  BY calendar_year
),
shares AS (                                          -- market share of each top product
    SELECT pqs.prod_id,
           pqs.calendar_year,
           ROUND(1.0 * pqs.sales / qt.total_sales, 4) AS share
    FROM   product_quarter_sales AS pqs
    JOIN   quarters_total       AS qt
           ON pqs.calendar_year = qt.calendar_year
),
pivot AS (                                           -- pivot shares into two columns
    SELECT prod_id,
           MAX(CASE WHEN calendar_year = 2019 THEN share END) AS share_2019,
           MAX(CASE WHEN calendar_year = 2020 THEN share END) AS share_2020
    FROM   shares
    GROUP  BY prod_id
),
final AS (                                           -- compute share change
    SELECT pr.prod_name,
           COALESCE(pv.share_2019, 0.0)                            AS share_2019,
           COALESCE(pv.share_2020, 0.0)                            AS share_2020,
           ROUND(COALESCE(pv.share_2020, 0.0) 
               - COALESCE(pv.share_2019, 0.0), 4)                  AS share_change
    FROM   pivot     AS pv
    JOIN   products  AS pr  ON pv.prod_id = pr.prod_id
)
SELECT *
FROM   final
ORDER  BY share_change DESC;