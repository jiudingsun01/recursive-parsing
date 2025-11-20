WITH
-- 1.  U.S. cities whose promo-999 sales grew at least 20% from Q4-2019 (1772) to Q4-2020 (1776)
city_growth AS (
    SELECT
        cu.cust_city                         AS city,
        SUM(CASE WHEN ti.calendar_quarter_id = 1772 THEN sa.amount_sold ELSE 0 END) AS sales_2019_q4,
        SUM(CASE WHEN ti.calendar_quarter_id = 1776 THEN sa.amount_sold ELSE 0 END) AS sales_2020_q4
    FROM   sales           AS sa
    JOIN   customers       AS cu ON sa.cust_id = cu.cust_id
    JOIN   countries       AS co ON cu.country_id = co.country_id
    JOIN   times           AS ti ON sa.time_id   = ti.time_id
    WHERE  sa.promo_id = 999
      AND (co.country_iso_code = 'US' OR co.country_name LIKE 'United States%')
      AND ti.calendar_quarter_id IN (1772, 1776)
    GROUP BY cu.cust_city
    HAVING sales_2019_q4 > 0
       AND sales_2020_q4 >= 1.20 * sales_2019_q4
),

-- 2.  All promo-999 sales occurring in those growth cities during the two quarters
filtered_sales AS (
    SELECT sa.*
    FROM   sales      AS sa
    JOIN   customers  AS cu ON sa.cust_id = cu.cust_id
    JOIN   countries  AS co ON cu.country_id = co.country_id
    JOIN   times      AS ti ON sa.time_id   = ti.time_id
    WHERE  sa.promo_id = 999
      AND (co.country_iso_code = 'US' OR co.country_name LIKE 'United States%')
      AND ti.calendar_quarter_id IN (1772, 1776)
      AND cu.cust_city IN (SELECT city FROM city_growth)
),

-- 3.  Sales per product per quarter
product_quarter_sales AS (
    SELECT
        fs.prod_id,
        ti.calendar_quarter_id,
        SUM(fs.amount_sold) AS prod_sales_qtr
    FROM   filtered_sales fs
    JOIN   times         ti ON fs.time_id = ti.time_id
    GROUP BY fs.prod_id, ti.calendar_quarter_id
),

-- 4.  Total sales per quarter
quarter_totals AS (
    SELECT
        ti.calendar_quarter_id,
        SUM(fs.amount_sold) AS total_sales_qtr
    FROM   filtered_sales fs
    JOIN   times         ti ON fs.time_id = ti.time_id
    GROUP BY ti.calendar_quarter_id
),

-- 5.  Share of each product in each quarter
product_shares AS (
    SELECT
        pqs.prod_id,
        pqs.calendar_quarter_id,
        CAST(pqs.prod_sales_qtr AS REAL) / qt.total_sales_qtr AS share
    FROM   product_quarter_sales pqs
    JOIN   quarter_totals     qt USING (calendar_quarter_id)
),

-- 6.  Change in share between the two quarters
product_share_change AS (
    SELECT
        prod_id,
        SUM(CASE WHEN calendar_quarter_id = 1772 THEN share ELSE 0 END) AS share_2019,
        SUM(CASE WHEN calendar_quarter_id = 1776 THEN share ELSE 0 END) AS share_2020,
        (SUM(CASE WHEN calendar_quarter_id = 1776 THEN share ELSE 0 END) -
         SUM(CASE WHEN calendar_quarter_id = 1772 THEN share ELSE 0 END)) AS share_diff
    FROM product_shares
    GROUP BY prod_id
),

-- 7.  Total sales per product (both quarters) for ranking
product_totals AS (
    SELECT
        prod_id,
        SUM(amount_sold) AS total_sales
    FROM   filtered_sales
    GROUP BY prod_id
),

-- 8.  Determine top 20% products by total sales
ranked AS (
    SELECT
        pt.*,
        ROW_NUMBER() OVER (ORDER BY pt.total_sales DESC) AS rn,
        COUNT(*)  OVER ()                                AS cnt
    FROM product_totals pt
),
top20 AS (
    -- ceiling(0.20 * cnt) implemented as integer math: ((cnt + 4) / 5)
    SELECT prod_id
    FROM   ranked
    WHERE  rn <= CAST( (cnt + 4) / 5 AS INTEGER )
),

-- 9.  Eligible products with their share difference (in percentage points)
eligible AS (
    SELECT
        psc.prod_id,
        psc.share_diff
    FROM   product_share_change psc
    JOIN   top20 USING (prod_id)
)

-- 10.  Product in top 20% with the smallest absolute change in share
SELECT
    pr.prod_id,
    pr.prod_name,
    ROUND(eligible.share_diff * 100.0, 4) AS percentage_point_change
FROM   eligible
JOIN   products pr USING (prod_id)
ORDER BY ABS(eligible.share_diff) ASC, pr.prod_id
LIMIT 1;