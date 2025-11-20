WITH
-- 1.  Sales per U.S. city in each target quarter
city_qtr_sales AS (
    SELECT  cu.cust_city                    AS city ,
            t.calendar_quarter_id          AS qtr ,
            SUM(s.amount_sold)             AS amt
    FROM    sales       s
    JOIN    customers   cu ON cu.cust_id   = s.cust_id
    JOIN    countries   co ON co.country_id= cu.country_id
    JOIN    times       t  ON t.time_id    = s.time_id
    WHERE   co.country_name = 'United States of America'
      AND   s.promo_id      = 999
      AND   t.calendar_quarter_id IN (1772,1776)          -- Q4-2019 , Q4-2020
    GROUP BY cu.cust_city , t.calendar_quarter_id
),

-- 2.  Cities whose sales grew by ≥ 20 % from Q4-2019 to Q4-2020
valid_cities AS (
    SELECT city
    FROM (
        SELECT city,
               SUM(CASE WHEN qtr = 1772 THEN amt END) AS amt_2019 ,
               SUM(CASE WHEN qtr = 1776 THEN amt END) AS amt_2020
        FROM   city_qtr_sales
        GROUP  BY city
    )
    WHERE amt_2019 IS NOT NULL
      AND amt_2020 IS NOT NULL
      AND amt_2020 >= 1.20 * amt_2019
),

-- 3.  Product-level sales in the two quarters, restricted to the valid cities
prod_qtr_sales AS (
    SELECT  s.prod_id ,
            t.calendar_quarter_id          AS qtr ,
            SUM(s.amount_sold)             AS amt
    FROM    sales       s
    JOIN    customers   cu ON cu.cust_id   = s.cust_id
    JOIN    countries   co ON co.country_id= cu.country_id
    JOIN    times       t  ON t.time_id    = s.time_id
    WHERE   co.country_name = 'United States of America'
      AND   s.promo_id      = 999
      AND   t.calendar_quarter_id IN (1772,1776)
      AND   cu.cust_city IN (SELECT city FROM valid_cities)
    GROUP BY s.prod_id , t.calendar_quarter_id
),

-- 4.  Quarter totals (denominator for market-share calculation)
qtr_totals AS (
    SELECT  qtr ,
            SUM(amt) AS tot_amt
    FROM    prod_qtr_sales
    GROUP BY qtr
),

-- 5.  Shares per product in each quarter
prod_shares AS (
    SELECT  pqs.prod_id ,
            pqs.qtr ,
            pqs.amt ,
            1.0 * pqs.amt / qt.tot_amt      AS share
    FROM    prod_qtr_sales pqs
    JOIN    qtr_totals   qt ON qt.qtr = pqs.qtr
),

-- 6.  Share change for every product
prod_share_change AS (
    SELECT  prod_id ,
            MAX(CASE WHEN qtr = 1772 THEN share END) AS share_2019 ,
            MAX(CASE WHEN qtr = 1776 THEN share END) AS share_2020
    FROM    prod_shares
    GROUP BY prod_id
),

-- 7.  Total sales per product (for ranking)
prod_totals AS (
    SELECT  prod_id ,
            SUM(amt) AS tot_sales
    FROM    prod_qtr_sales
    GROUP BY prod_id
),

-- 8.  Identify products in the top 20 % of total sales
ranked AS (
    SELECT  pt.* ,
            ROW_NUMBER() OVER (ORDER BY tot_sales DESC)        AS rn ,
            COUNT(*)    OVER ()                                AS cnt
    FROM    prod_totals pt
),
top_products AS (
    SELECT  prod_id , tot_sales
    FROM    ranked
    WHERE   rn <= cnt * 0.20          -- top 20 %
),

-- 9.  Combine share change with top-20 % products
final AS (
    SELECT  tp.prod_id ,
            psc.share_2019 ,
            psc.share_2020 ,
            ABS(COALESCE(psc.share_2020,0) - COALESCE(psc.share_2019,0)) AS share_change
    FROM    top_products       tp
    JOIN    prod_share_change  psc ON psc.prod_id = tp.prod_id
)

-- 10.  Product whose share changed the least
SELECT  pr.prod_name ,
        share_2019 ,
        share_2020 ,
        share_change
FROM    final
JOIN    products pr ON pr.prod_id = final.prod_id
ORDER BY share_change ASC
LIMIT 1;