WITH
-- 1. U.S. sales under promo_id = 999
us_sales AS (
    SELECT s.prod_id,
           s.cust_id,
           s.time_id,
           s.amount_sold,
           c.cust_city
    FROM   sales      s
    JOIN   customers  c  ON c.cust_id   = s.cust_id
    JOIN   countries  co ON co.country_id = c.country_id
    WHERE  co.country_iso_code = 'US'    -- United States
      AND  s.promo_id = 999
),
-- 2. City-level sales amounts for Q4-2019 (1772) and Q4-2020 (1776)
city_quarter_amt AS (
    SELECT us.cust_city                     AS city,
           t.calendar_quarter_id            AS quarter_id,
           SUM(us.amount_sold)              AS amt
    FROM   us_sales        us
    JOIN   times           t  ON t.time_id = us.time_id
    WHERE  t.calendar_quarter_id IN (1772, 1776)
    GROUP  BY us.cust_city, t.calendar_quarter_id
),
-- 3. Cities whose sales grew by at least 20 % from Q4-2019 to Q4-2020
qualifying_cities AS (
    SELECT  city
    FROM    (
        SELECT city,
               SUM(CASE WHEN quarter_id = 1772 THEN amt END) AS amt_2019,
               SUM(CASE WHEN quarter_id = 1776 THEN amt END) AS amt_2020
        FROM   city_quarter_amt
        GROUP  BY city
    )
    WHERE   amt_2019 IS NOT NULL
      AND   amt_2020 >= 1.20 * amt_2019
),
-- 4. Product-level amounts in those cities for each quarter
product_quarter_amt AS (
    SELECT us.prod_id,
           t.calendar_quarter_id AS quarter_id,
           SUM(us.amount_sold)   AS amt
    FROM   us_sales        us
    JOIN   qualifying_cities qc ON qc.city = us.cust_city
    JOIN   times            t   ON t.time_id = us.time_id
    WHERE  t.calendar_quarter_id IN (1772, 1776)
    GROUP  BY us.prod_id, t.calendar_quarter_id
),
-- 5. Total sales per quarter (needed for market-share)
quarter_totals AS (
    SELECT quarter_id,
           SUM(amt) AS total_amt
    FROM   product_quarter_amt
    GROUP  BY quarter_id
),
-- 6. Product market-share per quarter
product_share AS (
    SELECT pqa.prod_id,
           pqa.quarter_id,
           pqa.amt,
           pqa.amt * 1.0 / qt.total_amt AS share
    FROM   product_quarter_amt pqa
    JOIN   quarter_totals      qt USING (quarter_id)
),
-- 7. Per-product stats across the two quarters
product_stats AS (
    SELECT  prod_id,
            SUM(CASE WHEN quarter_id = 1772 THEN amt   END)  AS amt_2019,
            SUM(CASE WHEN quarter_id = 1776 THEN amt   END)  AS amt_2020,
            SUM(CASE WHEN quarter_id = 1772 THEN share END)  AS share_2019,
            SUM(CASE WHEN quarter_id = 1776 THEN share END)  AS share_2020,
            SUM(amt)                                         AS total_amt
    FROM    product_share
    GROUP   BY prod_id
    HAVING  share_2019 IS NOT NULL
       AND  share_2020 IS NOT NULL
),
-- 8. Keep only products in the top 20 % of total sales
ranked_products AS (
    SELECT ps.*,
           NTILE(5) OVER (ORDER BY total_amt DESC) AS quintile,
           ABS(share_2020 - share_2019)            AS abs_change
    FROM   product_stats ps
)
-- 9. Return the product (within top 20 %) with the smallest change in share
SELECT  p.prod_id,
        p.prod_name,
        ROUND(rp.share_2019, 4) AS share_q4_2019,
        ROUND(rp.share_2020, 4) AS share_q4_2020,
        ROUND(rp.share_2020 - rp.share_2019, 4) AS percentage_point_change
FROM    ranked_products rp
JOIN    products p ON p.prod_id = rp.prod_id
WHERE   rp.quintile = 1
ORDER BY rp.abs_change ASC, p.prod_id
LIMIT 1;