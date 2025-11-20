WITH sales_us_qtrs AS (
    -- Sales in the United States with promo_id = 999 during Q4-2019 (1772) and Q4-2020 (1776)
    SELECT  s.prod_id,
            s.cust_id,
            s.amount_sold,
            cu.cust_city,
            t.calendar_quarter_id
    FROM    sales      AS s
    JOIN    customers  AS cu ON s.cust_id = cu.cust_id
    JOIN    countries  AS co ON cu.country_id = co.country_id
    JOIN    times      AS t  ON s.time_id   = t.time_id
    WHERE   co."country_name" = 'United States of America'
      AND   s.promo_id        = 999
      AND   t.calendar_quarter_id IN (1772, 1776)          -- Q4-2019 & Q4-2020
),
-- Total sales per (city, quarter)
city_qtr AS (
    SELECT  cust_city,
            calendar_quarter_id,
            SUM(amount_sold) AS amt
    FROM    sales_us_qtrs
    GROUP BY cust_city, calendar_quarter_id
),
-- Cities whose Q4-2020 sales ≥ 120 % of Q4-2019 sales
growing_cities AS (
    SELECT  c19.cust_city
    FROM    city_qtr c19
    JOIN    city_qtr c20
           ON c20.cust_city = c19.cust_city
          AND c19.calendar_quarter_id = 1772
          AND c20.calendar_quarter_id = 1776
    WHERE   c19.amt > 0
      AND   c20.amt >= 1.2 * c19.amt
),
-- Sales restricted to those growing cities
eligible_sales AS (
    SELECT  *
    FROM    sales_us_qtrs
    WHERE   cust_city IN (SELECT cust_city FROM growing_cities)
),
-- Total (combined-quarter) sales per product
product_totals AS (
    SELECT  prod_id,
            SUM(amount_sold) AS total_sales
    FROM    eligible_sales
    GROUP BY prod_id
),
-- Keep products in the top 20 % of total sales
top_products AS (
    SELECT  prod_id
    FROM   (
        SELECT  prod_id,
                total_sales,
                NTILE(5) OVER (ORDER BY total_sales DESC) AS tile   -- tile = 1 → top 20 %
        FROM    product_totals
    )
    WHERE   tile = 1
),
-- Sales per product per quarter (for top products only)
product_qtr_sales AS (
    SELECT  prod_id,
            calendar_quarter_id,
            SUM(amount_sold) AS qtr_sales
    FROM    eligible_sales
    WHERE   prod_id IN (SELECT prod_id FROM top_products)
    GROUP BY prod_id, calendar_quarter_id
),
-- Overall sales per quarter (denominator for share)
overall_qtr_totals AS (
    SELECT  calendar_quarter_id,
            SUM(amount_sold) AS tot_qtr_sales
    FROM    eligible_sales
    GROUP BY calendar_quarter_id
),
-- Market share of each product in each quarter
product_share AS (
    SELECT  p.prod_id,
            p.calendar_quarter_id,
            p.qtr_sales * 1.0 / o.tot_qtr_sales AS share
    FROM    product_qtr_sales p
    JOIN    overall_qtr_totals o
           ON o.calendar_quarter_id = p.calendar_quarter_id
),
-- Percentage-point change in share between Q4-2019 and Q4-2020
share_change AS (
    SELECT  s19.prod_id,
            s19.share AS share_2019_q4,
            s20.share AS share_2020_q4,
            ABS(s20.share - s19.share) AS pp_change
    FROM    product_share s19
    JOIN    product_share s20
           ON s20.prod_id = s19.prod_id
          AND s19.calendar_quarter_id = 1772   -- Q4-2019
          AND s20.calendar_quarter_id = 1776   -- Q4-2020
)
-- Final answer: product with the smallest percentage-point change
SELECT  pr.prod_name,
        ROUND(share_change.pp_change * 100, 4) AS percentage_point_change
FROM    share_change
JOIN    products pr ON pr.prod_id = share_change.prod_id
ORDER BY share_change.pp_change ASC, pr.prod_name
LIMIT 1;