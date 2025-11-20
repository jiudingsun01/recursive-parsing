WITH
-- 1. Sales in the United States (promo_id = 999) for the two quarters of interest
sales_us AS (
    SELECT  s.prod_id,
            cu.cust_city,
            s.amount_sold,
            t.calendar_quarter_id
    FROM    sales      AS s
    JOIN    customers  AS cu ON s.cust_id   = cu.cust_id
    JOIN    countries  AS co ON cu.country_id = co.country_id
    JOIN    times      AS t  ON s.time_id   = t.time_id
    WHERE   s.promo_id = 999
      AND   (co.country_iso_code = 'US' OR co.country_name = 'United States')
      AND   t.calendar_quarter_id IN (1772, 1776)          -- Q4-2019 & Q4-2020
),

-- 2. Cities whose total sales grew at least 20 % from Q4-2019 to Q4-2020
increased_cities AS (
    SELECT  cust_city,
            SUM(CASE WHEN calendar_quarter_id = 1772 THEN amount_sold END) AS sales_2019,
            SUM(CASE WHEN calendar_quarter_id = 1776 THEN amount_sold END) AS sales_2020
    FROM    sales_us
    GROUP BY cust_city
    HAVING  sales_2019 > 0
       AND  sales_2020 >= 1.2 * sales_2019
),

-- 3. Filter sales to those cities only
filtered_sales AS (
    SELECT s.*
    FROM   sales_us AS s
    JOIN   increased_cities AS ic USING (cust_city)
),

-- 4. Product-level sales (and grand totals) for the two quarters
prod_sales AS (
    SELECT  prod_id,
            SUM(CASE WHEN calendar_quarter_id = 1772 THEN amount_sold END) AS sales_2019,
            SUM(CASE WHEN calendar_quarter_id = 1776 THEN amount_sold END) AS sales_2020,
            SUM(amount_sold)                                              AS total_sales
    FROM    filtered_sales
    GROUP BY prod_id
),
overall_totals AS (
    SELECT  SUM(CASE WHEN calendar_quarter_id = 1772 THEN amount_sold END) AS total_2019,
            SUM(CASE WHEN calendar_quarter_id = 1776 THEN amount_sold END) AS total_2020
    FROM    filtered_sales
),

-- 5. Shares and their change
prod_with_share AS (
    SELECT  p.*,
            p.sales_2019 / ot.total_2019                                    AS share_2019,
            p.sales_2020 / ot.total_2020                                    AS share_2020,
            ABS( (p.sales_2020 / ot.total_2020) - 
                 (p.sales_2019 / ot.total_2019) )                           AS share_change
    FROM    prod_sales  AS p
    CROSS JOIN overall_totals AS ot
),

-- 6. Rank products by total sales to get the top 20 %
ranked_products AS (
    SELECT  pw.*,
            ROW_NUMBER() OVER (ORDER BY total_sales DESC)  AS rn,
            COUNT(*)    OVER ()                            AS cnt
    FROM    prod_with_share  AS pw
),
top_twenty_pct AS (
    SELECT *
    FROM   ranked_products
    WHERE  rn <= cnt * 0.20
),
min_change AS (
    SELECT MIN(share_change) AS min_diff
    FROM   top_twenty_pct
)

-- 7. Final result: product(s) with the smallest share-change inside the top 20 %
SELECT  prod_id
FROM    top_twenty_pct, min_change
WHERE   share_change = min_diff;