WITH
-- 1.  Base sales for Q4-2019 and Q4-2020, “no-promotion” rows (promo_id = 999),
--     customers whose country name starts with “United States”
base_sales AS (
    SELECT  s.prod_id,
            cu.cust_city,
            t.calendar_year       AS yr,
            s.amount_sold
    FROM    sales     AS s
    JOIN    times     AS t  ON t.time_id  = s.time_id
    JOIN    customers AS cu ON cu.cust_id = s.cust_id
    JOIN    countries AS co ON co.country_id = cu.country_id
    WHERE   co.country_name LIKE 'United States%'           -- United States customers
      AND   s.promo_id = 999                                -- no promotion
      AND   t.calendar_quarter_number = 4                   -- Q4
      AND   t.calendar_year IN (2019, 2020)
),
-- 2.  Q4 sales per (city, year)
city_year_sales AS (
    SELECT  cust_city,
            yr,
            SUM(amount_sold) AS city_sales
    FROM    base_sales
    GROUP BY cust_city, yr
),
-- 3.  Cities whose Q4-2020 sales ≥ 120 % of Q4-2019 sales
growth_cities AS (
    SELECT  c19.cust_city
    FROM    city_year_sales AS c19
    JOIN    city_year_sales AS c20
           ON c20.cust_city = c19.cust_city
          AND c19.yr = 2019
          AND c20.yr = 2020
    WHERE   c20.city_sales >= 1.20 * c19.city_sales
),
-- 4.  Sales restricted to those cities
eligible_sales AS (
    SELECT  bs.*
    FROM    base_sales AS bs
    WHERE   bs.cust_city IN (SELECT cust_city FROM growth_cities)
),
-- 5.  Total (2019+2020) sales per product in eligible cities
prod_totals AS (
    SELECT  prod_id,
            SUM(amount_sold) AS tot_sales
    FROM    eligible_sales
    GROUP BY prod_id
),
-- 6.  Rank products by total sales and keep the top 20 %
ranked_products AS (
    SELECT  prod_id,
            tot_sales,
            NTILE(5) OVER (ORDER BY tot_sales DESC) AS tile   -- 5 tiles ≈ 20 % each
    FROM    prod_totals
),
top_products AS (
    SELECT  prod_id
    FROM    ranked_products
    WHERE   tile = 1                                          -- top 20 %
),
-- 7.  Product–year sales for the top products
product_year_sales AS (
    SELECT  es.prod_id,
            es.yr,
            SUM(es.amount_sold) AS sales
    FROM    eligible_sales AS es
    WHERE   es.prod_id IN (SELECT prod_id FROM top_products)
    GROUP BY es.prod_id, es.yr
),
-- 8.  Total market sales per year in the eligible cities
year_totals AS (
    SELECT  yr,
            SUM(amount_sold) AS total_sales
    FROM    eligible_sales
    GROUP BY yr
),
-- 9.  Shares of each top product in each year
product_shares AS (
    SELECT  pys.prod_id,
            pys.yr,
            pys.sales,
            yt.total_sales,
            CAST(pys.sales AS REAL) / yt.total_sales AS share
    FROM    product_year_sales AS pys
    JOIN    year_totals       AS yt ON yt.yr = pys.yr
)
-- 10.  Assemble final result: share in each year and change
SELECT  tp.prod_id,
        pr.prod_name,
        ROUND(COALESCE(ps19.share, 0), 4) AS share_2019_q4,
        ROUND(COALESCE(ps20.share, 0), 4) AS share_2020_q4,
        ROUND(COALESCE(ps20.share, 0) - COALESCE(ps19.share, 0), 4) AS share_change
FROM    top_products      AS tp
LEFT JOIN product_shares  AS ps19
       ON ps19.prod_id = tp.prod_id AND ps19.yr = 2019
LEFT JOIN product_shares  AS ps20
       ON ps20.prod_id = tp.prod_id AND ps20.yr = 2020
JOIN    products          AS pr  ON pr.prod_id = tp.prod_id
ORDER BY share_change DESC;