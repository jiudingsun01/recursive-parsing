WITH us_q4_sales AS (
    /* 1.  All United-States sales with NO promotion (promo_id = 999) in Q4-2019 & Q4-2020 */
    SELECT
        s.amount_sold,
        s.prod_id,
        c.cust_city,
        t.calendar_year       AS yr          -- 2019 or 2020
    FROM   sales      s
    JOIN   customers  c  ON c.cust_id   = s.cust_id
    JOIN   countries  cn ON cn.country_id = c.country_id
    JOIN   times      t  ON t.time_id   = s.time_id
    WHERE  cn.country_name LIKE 'United States%'          -- United States only
      AND  s.promo_id = 999                               -- no promotion
      AND  t.calendar_quarter_number = 4                  -- Q4
      AND  t.calendar_year IN (2019, 2020)                -- the two years of interest
),
/* 2.  Cities whose total Q4 sales grew ≥ 20 % from 2019 → 2020 */
city_growth AS (
    SELECT
        cust_city,
        SUM(CASE WHEN yr = 2019 THEN amount_sold END) AS sales_2019,
        SUM(CASE WHEN yr = 2020 THEN amount_sold END) AS sales_2020
    FROM   us_q4_sales
    GROUP  BY cust_city
    HAVING sales_2019 > 0
       AND sales_2020 >= 1.20 * sales_2019
),
/* 3.  Keep only sales that happened in the growing cities */
filtered_sales AS (
    SELECT s.*
    FROM   us_q4_sales s
    JOIN   city_growth g  ON g.cust_city = s.cust_city
),
/* 4.  Rank products by their TOTAL Q4 (2019+2020) sales in the growing cities */
product_totals AS (
    SELECT
        prod_id,
        SUM(amount_sold) AS tot_sales
    FROM   filtered_sales
    GROUP  BY prod_id
),
ranked_products AS (
    SELECT
        prod_id,
        tot_sales,
        NTILE(5) OVER (ORDER BY tot_sales DESC) AS quint
    FROM   product_totals
),
top_products AS (
    /* 5.  Top 20 % products (quint = 1) */
    SELECT prod_id
    FROM   ranked_products
    WHERE  quint = 1
),
/* 6.  Sales of the top products by year */
top_product_year_sales AS (
    SELECT
        fs.prod_id,
        fs.yr,
        SUM(fs.amount_sold) AS prod_year_sales
    FROM   filtered_sales fs
    JOIN   top_products  tp ON tp.prod_id = fs.prod_id
    GROUP  BY fs.prod_id, fs.yr
),
/* 7.  Total market (all-product) sales by year in the growing cities */
year_totals AS (
    SELECT
        yr,
        SUM(amount_sold) AS year_sales
    FROM   filtered_sales
    GROUP  BY yr
),
/* 8.  Compute each top product’s share in 2019 & 2020 */
product_shares AS (
    SELECT
        t.prod_id,
        t.yr,
        1.0 * t.prod_year_sales / y.year_sales AS share
    FROM   top_product_year_sales t
    JOIN   year_totals            y ON y.yr = t.yr
),
/* 9.  Pivot shares and calculate share change */
product_share_change AS (
    SELECT
        prod_id,
        COALESCE(MAX(CASE WHEN yr = 2019 THEN share END), 0) AS share_2019,
        COALESCE(MAX(CASE WHEN yr = 2020 THEN share END), 0) AS share_2020
    FROM   product_shares
    GROUP  BY prod_id
)
SELECT
    psc.prod_id,
    PRINTF('%.4f', psc.share_2019) AS share_2019,
    PRINTF('%.4f', psc.share_2020) AS share_2020,
    PRINTF('%.4f', psc.share_2020 - psc.share_2019) AS share_change
FROM   product_share_change psc
ORDER  BY (psc.share_2020 - psc.share_2019) DESC;