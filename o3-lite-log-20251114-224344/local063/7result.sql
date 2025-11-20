WITH relevant_sales AS (
    /* 1. Sales in US, promo_id = 999, only Q4-2019 (1772) and Q4-2020 (1776) */
    SELECT  s.prod_id,
            s.amount_sold,
            c.cust_city,
            t.calendar_quarter_id          AS quarter
    FROM    sales      AS s
    JOIN    customers  AS c   ON s.cust_id   = c.cust_id
    JOIN    countries  AS co  ON c.country_id = co.country_id
    JOIN    times      AS t   ON s.time_id   = t.time_id
    WHERE   co.country_iso_code = 'US'
      AND   s.promo_id = 999
      AND   t.calendar_quarter_id IN (1772,1776)
),
/* 2. Cities whose sales grew ≥20 % from Q4-2019 to Q4-2020 */
city_growth AS (
    SELECT  cust_city,
            SUM(CASE WHEN quarter = 1772 THEN amount_sold ELSE 0 END) AS sales_2019,
            SUM(CASE WHEN quarter = 1776 THEN amount_sold ELSE 0 END) AS sales_2020
    FROM    relevant_sales
    GROUP BY cust_city
    HAVING  sales_2019 > 0
       AND  sales_2020 >= 1.20 * sales_2019
),
/* 3. Keep only sales that happened in the qualifying cities */
filtered_sales AS (
    SELECT rs.*
    FROM   relevant_sales rs
    JOIN   city_growth cg
           ON rs.cust_city = cg.cust_city
),
/* 4. Product-level sales per quarter within the qualifying cities */
prod_qtr_sales AS (
    SELECT  prod_id,
            quarter,
            SUM(amount_sold) AS prod_sales
    FROM    filtered_sales
    GROUP BY prod_id, quarter
),
/* 5. Total sales (all products) per quarter */
total_qtr_sales AS (
    SELECT  quarter,
            SUM(prod_sales) AS total_sales
    FROM    prod_qtr_sales
    GROUP BY quarter
),
/* 6. Share of each product in each quarter */
product_shares AS (
    SELECT  pqs.prod_id,
            pqs.quarter,
            pqs.prod_sales,
            tqs.total_sales,
            1.0 * pqs.prod_sales / tqs.total_sales AS share
    FROM    prod_qtr_sales pqs
    JOIN    total_qtr_sales tqs USING (quarter)
),
/* 7. Share change per product between the two quarters */
share_change AS (
    SELECT  prod_id,
            MAX(CASE WHEN quarter = 1772 THEN share END) AS share_2019,
            MAX(CASE WHEN quarter = 1776 THEN share END) AS share_2020
    FROM    product_shares
    GROUP BY prod_id
),
/* 8. Total sales per product across both quarters (for ranking) */
product_totals AS (
    SELECT  prod_id,
            SUM(prod_sales) AS total_prod_sales
    FROM    prod_qtr_sales
    GROUP BY prod_id
),
/* 9. Rank products by total sales and keep top 20 % */
ranked AS (
    SELECT  pt.prod_id,
            pt.total_prod_sales,
            sc.share_2019,
            sc.share_2020,
            ABS(COALESCE(sc.share_2020,0) - COALESCE(sc.share_2019,0)) AS abs_change,
            ROW_NUMBER() OVER (ORDER BY pt.total_prod_sales DESC)               AS rn,
            COUNT(*)     OVER ()                                                AS cnt
    FROM    product_totals pt
    JOIN    share_change   sc ON pt.prod_id = sc.prod_id
),
top_20 AS (
    SELECT *
    FROM   ranked
    WHERE  (rn - 1) * 1.0 / cnt < 0.20       -- Top 20%
)
/* 10. Product in top 20 % with smallest absolute share change */
SELECT  p.prod_id,
        p.prod_name,
        t.abs_change
FROM    top_20 t
JOIN    products p ON p.prod_id = t.prod_id
ORDER BY t.abs_change ASC, p.prod_id
LIMIT 1;