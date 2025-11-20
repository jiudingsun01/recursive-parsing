WITH us_customers AS (
    SELECT c.cust_id,
           c.cust_city
    FROM   customers  c
    JOIN   countries  co
           ON co.country_id = c.country_id
    WHERE  co.country_iso_code = 'US'          -- only United States
),
filtered_sales AS (
    SELECT s.prod_id,
           s.cust_id,
           s.amount_sold,
           cu.cust_city,
           t.calendar_quarter_id
    FROM   sales  s
    JOIN   us_customers cu ON cu.cust_id = s.cust_id
    JOIN   times  t        ON t.time_id   = s.time_id
    WHERE  s.promo_id = 999
      AND  t.calendar_quarter_id IN (1772,1776)   -- Q4-2019 & Q4-2020
),
city_quarter_sales AS (
    SELECT cust_city,
           calendar_quarter_id,
           SUM(amount_sold) AS amt
    FROM   filtered_sales
    GROUP  BY cust_city, calendar_quarter_id
),
qualified_cities AS (          -- cities whose sales grew ≥20 %
    SELECT c19.cust_city
    FROM   city_quarter_sales c19
    JOIN   city_quarter_sales c20
           ON c20.cust_city            = c19.cust_city
          AND c19.calendar_quarter_id  = 1772       -- Q4-2019
          AND c20.calendar_quarter_id  = 1776       -- Q4-2020
    WHERE  c20.amt >= 1.2 * c19.amt
),
qualified_sales AS (
    SELECT fs.*
    FROM   filtered_sales fs
    WHERE  fs.cust_city IN (SELECT cust_city FROM qualified_cities)
),
prod_quarter AS (              -- product sales by quarter
    SELECT prod_id,
           calendar_quarter_id,
           SUM(amount_sold) AS amt
    FROM   qualified_sales
    GROUP  BY prod_id, calendar_quarter_id
),
total_quarter AS (             -- total sales (all products) per quarter
    SELECT calendar_quarter_id,
           SUM(amount_sold) AS total_amt
    FROM   qualified_sales
    GROUP  BY calendar_quarter_id
),
prod_share AS (                -- product share within each quarter
    SELECT pq.prod_id,
           pq.calendar_quarter_id,
           pq.amt * 1.0 / tq.total_amt AS share
    FROM   prod_quarter pq
    JOIN   total_quarter tq USING (calendar_quarter_id)
),
share_diff AS (                -- share change between the two quarters
    SELECT s19.prod_id,
           s19.share AS share_2019,
           s20.share AS share_2020,
           (s20.share - s19.share) AS diff
    FROM   prod_share s19
    JOIN   prod_share s20
           ON s20.prod_id              = s19.prod_id
          AND s19.calendar_quarter_id  = 1772
          AND s20.calendar_quarter_id  = 1776
),
prod_total AS (                -- total sales (both quarters) per product
    SELECT prod_id,
           SUM(amt) AS tot_amt
    FROM   prod_quarter
    GROUP  BY prod_id
),
ranked AS (                     -- rank products by total sales
    SELECT sd.prod_id,
           sd.diff,
           ABS(sd.diff) AS abs_diff,
           pt.tot_amt,
           ROW_NUMBER() OVER (ORDER BY pt.tot_amt DESC) AS rn,
           COUNT(*)  OVER () AS cnt
    FROM   share_diff sd
    JOIN   prod_total pt ON pt.prod_id = sd.prod_id
),
top20 AS (                      -- keep top 20 % by total sales
    SELECT *
    FROM   ranked
    WHERE  rn <= (cnt + 4) / 5      -- ceiling of 20 % = (cnt+4)/5
)
SELECT p.prod_id,
       p.prod_name,
       t.diff AS share_difference
FROM   top20 t
JOIN   products p ON p.prod_id = t.prod_id
ORDER  BY t.abs_diff ASC
LIMIT 1;