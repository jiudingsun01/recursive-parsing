WITH
/* 1. keep only US sales done with promo_id 999 in the two quarters of interest */
filtered_sales AS (
    SELECT  s.prod_id,
            c.cust_city,
            t.calendar_quarter_id  AS quarter_id,
            s.amount_sold
    FROM    sales      AS s
    JOIN    times      AS t  ON t.time_id   = s.time_id
    JOIN    customers  AS c  ON c.cust_id   = s.cust_id
    JOIN    countries  AS co ON co.country_id = c.country_id
    WHERE   co.country_name LIKE 'United States%'      -- U.S. only
      AND   s.promo_id = 999                           -- required promotion
      AND   t.calendar_quarter_id IN (1772,1776)       -- Q4-2019 and Q4-2020
),
/* 2. total sales per city for each quarter */
city_quarter_sales AS (
    SELECT  cust_city,
            quarter_id,
            SUM(amount_sold) AS city_sales
    FROM    filtered_sales
    GROUP BY cust_city, quarter_id
),
/* 3. cities whose sales grew at least 20 % from Q4-2019 to Q4-2020 */
growing_cities AS (
    SELECT  c19.cust_city
    FROM    city_quarter_sales  AS c19
    JOIN    city_quarter_sales  AS c20
           ON c19.cust_city = c20.cust_city
          AND c19.quarter_id = 1772
          AND c20.quarter_id = 1776
    WHERE   c20.city_sales >= 1.20 * c19.city_sales
),
/* 4. keep only sales that happened in those growing cities */
eligible_sales AS (
    SELECT fs.*
    FROM   filtered_sales AS fs
    JOIN   growing_cities AS gc
      ON   gc.cust_city = fs.cust_city
),
/* 5. product sales per quarter */
prod_qtr_sales AS (
    SELECT  prod_id,
            quarter_id,
            SUM(amount_sold) AS prod_sales
    FROM    eligible_sales
    GROUP BY prod_id, quarter_id
),
/* 6. total market size (all products) per quarter */
total_qtr_sales AS (
    SELECT  quarter_id,
            SUM(prod_sales) AS total_sales
    FROM    prod_qtr_sales
    GROUP BY quarter_id
),
/* 7. each product’s share of the market in each quarter */
prod_share AS (
    SELECT  pqs.prod_id,
            pqs.quarter_id,
            CAST(pqs.prod_sales AS REAL) / ts.total_sales AS share
    FROM    prod_qtr_sales  AS pqs
    JOIN    total_qtr_sales AS ts
      ON    ts.quarter_id = pqs.quarter_id
),
/* 8. total amount per product across both quarters –
      rank them and keep the top 20 % (NTILE(5)=1)          */
prod_total AS (
    SELECT  prod_id,
            SUM(prod_sales)             AS total_amt,
            NTILE(5) OVER (ORDER BY SUM(prod_sales) DESC) AS quint
    FROM    prod_qtr_sales
    GROUP BY prod_id
),
top_products AS (
    SELECT prod_id
    FROM   prod_total
    WHERE  quint = 1                      -- upper 20 %
),
/* 9. pivot shares for the two quarters for those top products */
share_pivot AS (
    SELECT  tp.prod_id,
            MAX(CASE WHEN quarter_id = 1772 THEN share ELSE 0 END) AS share_2019,
            MAX(CASE WHEN quarter_id = 1776 THEN share ELSE 0 END) AS share_2020
    FROM    top_products AS tp
    LEFT JOIN prod_share AS ps
           ON ps.prod_id = tp.prod_id
    GROUP BY tp.prod_id
),
/* 10. absolute percentage-point change in market share */
share_change AS (
    SELECT  prod_id,
            share_2019,
            share_2020,
            ABS(share_2020 - share_2019) AS abs_diff
    FROM    share_pivot
)

/* 11. product with the smallest change */
SELECT  prod_id
FROM    share_change
ORDER BY abs_diff
LIMIT 1;