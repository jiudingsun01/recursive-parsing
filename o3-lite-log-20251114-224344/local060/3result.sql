WITH
/* 1. U.S. customers (iso-code = 'US' OR country name starts with 'United States') */
usa_customers AS (
    SELECT c.cust_id,
           c.cust_city
    FROM   customers  c
    JOIN   countries  co
           ON c.country_id = co.country_id
    WHERE  co.country_iso_code = 'US'
        OR co.country_name    LIKE 'United States%'
),

/* 2. Q4-2019 & Q4-2020 sales with “no promotion” (promo_id 999 or 9999) */
sales_q4_nopromo AS (
    SELECT s.prod_id,
           uc.cust_city                 AS city,
           t.calendar_year              AS year,
           s.amount_sold
    FROM   sales  s
    JOIN   times  t   ON t.time_id = s.time_id
    JOIN   usa_customers uc ON uc.cust_id = s.cust_id
    WHERE  t.calendar_year IN (2019, 2020)
      AND  t.calendar_quarter_number = 4
      AND  s.promo_id IN (999, 9999)          -- “no promotion”
),

/* 3. Total Q4 sales per city & year                                  */
city_year_sales AS (
    SELECT city,
           year,
           SUM(amount_sold) AS sales
    FROM   sales_q4_nopromo
    GROUP  BY city, year
),

/* 4. Cities whose Q4 sales grew ≥20 % from 2019→2020                 */
growing_cities AS (
    SELECT c19.city
    FROM   city_year_sales c19
    JOIN   city_year_sales c20
           ON c19.city = c20.city
          AND c19.year = 2019
          AND c20.year = 2020
    WHERE  c20.sales >= 1.20 * c19.sales
),

/* 5. Overall product sales (both years) in those cities              */
prod_overall_sales AS (
    SELECT s.prod_id,
           SUM(s.amount_sold) AS total_sales
    FROM   sales_q4_nopromo s
    WHERE  s.city IN (SELECT city FROM growing_cities)
    GROUP  BY s.prod_id
),

/* 6. Top 20 % products by overall sales                              */
ranked AS (
    SELECT prod_id,
           total_sales,
           ROW_NUMBER() OVER (ORDER BY total_sales DESC) AS rn,
           COUNT(*)  OVER ()                             AS cnt
    FROM   prod_overall_sales
),
top_products AS (
    SELECT prod_id
    FROM   ranked
    WHERE  rn <= cnt * 0.20
),

/* 7. Sales per top product & year in the growing cities              */
prod_year_sales AS (
    SELECT s.prod_id,
           s.year,
           SUM(s.amount_sold) AS sales
    FROM   sales_q4_nopromo s
    WHERE  s.city    IN (SELECT city FROM growing_cities)
      AND  s.prod_id IN (SELECT prod_id FROM top_products)
    GROUP  BY s.prod_id, s.year
),

/* 8. Total sales (all products) per year in the growing cities       */
total_year_sales AS (
    SELECT year,
           SUM(amount_sold) AS total_sales
    FROM   sales_q4_nopromo
    WHERE  city IN (SELECT city FROM growing_cities)
    GROUP  BY year
),

/* 9. Gather product sales for 2019 & 2020                            */
product_shares AS (
    SELECT tp.prod_id,
           SUM(CASE WHEN pys.year = 2019 THEN pys.sales ELSE 0 END) AS sales_2019,
           SUM(CASE WHEN pys.year = 2020 THEN pys.sales ELSE 0 END) AS sales_2020
    FROM   top_products tp
    LEFT  JOIN prod_year_sales pys
           ON tp.prod_id = pys.prod_id
    GROUP  BY tp.prod_id
)

/* 10. Compute shares and their change                                */
SELECT  ps.prod_id,
        pr.prod_name,
        ROUND(ps.sales_2019 / ts19.total_sales, 4) AS share_2019,
        ROUND(ps.sales_2020 / ts20.total_sales, 4) AS share_2020,
        ROUND((ps.sales_2020 / ts20.total_sales) -
              (ps.sales_2019 / ts19.total_sales), 4) AS share_change
FROM    product_shares ps
JOIN    products pr     ON pr.prod_id = ps.prod_id
JOIN    total_year_sales ts19 ON ts19.year = 2019
JOIN    total_year_sales ts20 ON ts20.year = 2020
ORDER BY share_change DESC;