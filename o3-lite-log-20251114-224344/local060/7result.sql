WITH
-- 1.  All Q4-sales without promotions for U.S. customers
us_sales AS (
    SELECT
        s.prod_id,
        c.cust_city               AS city,
        t.calendar_year           AS year,
        s.amount_sold
    FROM   sales      s
    JOIN   customers  c   ON c.cust_id   = s.cust_id
    JOIN   countries  cn  ON cn.country_id = c.country_id
    JOIN   times      t   ON t.time_id   = s.time_id
    WHERE  cn.country_name LIKE 'United States%'        -- U.S. only
      AND  s.promo_id = 999                             -- “no promotion”
      AND  t.calendar_year IN (2019, 2020)
      AND  t.calendar_quarter_number = 4                -- Q4
),
--------------------------------------------------------
-- 2.  Total Q4 sales per city & year
city_year_sales AS (
    SELECT city,
           year,
           SUM(amount_sold) AS total_sales
    FROM   us_sales
    GROUP  BY city, year
),
--------------------------------------------------------
-- 3.  Cities whose Q4-sales grew ≥ 20 % from 2019→2020
rising_cities AS (
    SELECT c19.city
    FROM   city_year_sales c19
    JOIN   city_year_sales c20
           ON c20.city = c19.city
    WHERE  c19.year = 2019
      AND  c20.year = 2020
      AND  c20.total_sales >= 1.20 * c19.total_sales
),
--------------------------------------------------------
-- 4.  Sales restricted to those rising cities
sales_rc AS (
    SELECT *
    FROM   us_sales
    WHERE  city IN (SELECT city FROM rising_cities)
),
--------------------------------------------------------
-- 5.  Rank products by combined Q4 sales in rising cities
product_rank AS (
    SELECT
        prod_id,
        SUM(amount_sold)                            AS total_sales,
        NTILE(5) OVER (ORDER BY SUM(amount_sold) DESC) AS tile      -- top 20 % → tile = 1
    FROM   sales_rc
    GROUP  BY prod_id
),
top_products AS (
    SELECT prod_id
    FROM   product_rank
    WHERE  tile = 1
),
--------------------------------------------------------
-- 6.  Sales per top product & year
prod_year_sales AS (
    SELECT
        prod_id,
        year,
        SUM(amount_sold) AS sales
    FROM   sales_rc
    WHERE  prod_id IN (SELECT prod_id FROM top_products)
    GROUP  BY prod_id, year
),
--------------------------------------------------------
-- 7.  Total sales (all products) per year in rising cities
total_year_sales AS (
    SELECT year,
           SUM(amount_sold) AS total_sales
    FROM   sales_rc
    GROUP  BY year
),
--------------------------------------------------------
-- 8.  Pivot product sales and compute market shares
shares AS (
    SELECT
        tp.prod_id,
        p.prod_name,
        COALESCE(SUM(CASE WHEN pys.year = 2019 THEN pys.sales END),0) AS sales_2019,
        COALESCE(SUM(CASE WHEN pys.year = 2020 THEN pys.sales END),0) AS sales_2020,
        ty19.total_sales                                             AS tot_2019,
        ty20.total_sales                                             AS tot_2020
    FROM   top_products        tp
    LEFT   JOIN prod_year_sales pys ON pys.prod_id = tp.prod_id
    JOIN   products            p   ON p.prod_id  = tp.prod_id
    JOIN   total_year_sales    ty19 ON ty19.year = 2019
    JOIN   total_year_sales    ty20 ON ty20.year = 2020
    GROUP  BY tp.prod_id
)
--------------------------------------------------------
SELECT
    prod_id,
    prod_name,
    ROUND(CASE WHEN tot_2019 > 0 THEN sales_2019 * 1.0 / tot_2019 END, 4) AS share_2019,
    ROUND(CASE WHEN tot_2020 > 0 THEN sales_2020 * 1.0 / tot_2020 END, 4) AS share_2020,
    ROUND(
        (CASE WHEN tot_2020 > 0 THEN sales_2020 * 1.0 / tot_2020 END) -
        (CASE WHEN tot_2019 > 0 THEN sales_2019 * 1.0 / tot_2019 END)
    , 4) AS share_change
FROM   shares
ORDER  BY share_change DESC;