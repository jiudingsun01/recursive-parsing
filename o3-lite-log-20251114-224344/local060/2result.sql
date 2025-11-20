WITH
-- 1) Q4 sales in the USA without promotions
q4_sales AS (
    SELECT  s.prod_id,
            s.cust_id,
            c.cust_city,
            t.calendar_year,
            s.amount_sold
    FROM    sales      AS s
    JOIN    times      AS t ON t.time_id = s.time_id
    JOIN    customers  AS c ON c.cust_id = s.cust_id
    JOIN    countries  AS co ON co.country_id = c.country_id
    WHERE   co.country_name = 'United States of America'
      AND   s.promo_id       = 999                 -- no-promotion sales
      AND   t.calendar_quarter_number = 4          -- Q4
      AND   t.calendar_year IN (2019, 2020)
),

-- 2) cities whose Q4 sales grew at least 20 % from 2019 to 2020
city_q4_totals AS (
    SELECT  cust_city,
            SUM(CASE WHEN calendar_year = 2019 THEN amount_sold END) AS sales_2019,
            SUM(CASE WHEN calendar_year = 2020 THEN amount_sold END) AS sales_2020
    FROM    q4_sales
    GROUP BY cust_city
    HAVING  sales_2019 > 0
       AND  sales_2020 >= 1.20 * sales_2019
),

-- 3) sales restricted to the growing cities
sel_sales AS (
    SELECT q.*
    FROM   q4_sales AS q
    JOIN   city_q4_totals AS g
           ON g.cust_city = q.cust_city
),

-- 4) total sales per product (both years combined) in the selected cities
prod_tot AS (
    SELECT  prod_id,
            SUM(amount_sold) AS tot_sales
    FROM    sel_sales
    GROUP BY prod_id
),

-- 5) rank products and keep the top 20 %
ranked_prods AS (
    SELECT  prod_id,
            NTILE(5) OVER (ORDER BY tot_sales DESC) AS tile     -- tile = 1 → top 20 %
    FROM    prod_tot
),
top_prods AS (
    SELECT  prod_id
    FROM    ranked_prods
    WHERE   tile = 1
),

-- 6) product-year sales and corresponding total market (for share calculation)
prod_year_sales AS (
    SELECT  s.prod_id,
            s.calendar_year,
            SUM(s.amount_sold) AS prod_sales
    FROM    sel_sales AS s
    JOIN    top_prods tp ON tp.prod_id = s.prod_id
    GROUP BY s.prod_id, s.calendar_year
),
year_totals AS (
    SELECT  calendar_year,
            SUM(amount_sold) AS year_sales
    FROM    sel_sales
    GROUP BY calendar_year
),
prod_shares AS (
    SELECT  pys.prod_id,
            pys.calendar_year,
            pys.prod_sales * 1.0 / yt.year_sales AS share
    FROM    prod_year_sales AS pys
    JOIN    year_totals     AS yt
          ON yt.calendar_year = pys.calendar_year
)

-- 7) pivot shares, compute change and return results
SELECT  ps19.prod_id,
        pr.prod_name,
        ROUND(ps19.share, 4) AS share_2019,
        ROUND(ps20.share, 4) AS share_2020,
        ROUND(ps20.share - ps19.share, 4) AS share_change
FROM    prod_shares AS ps19
JOIN    prod_shares AS ps20
       ON ps20.prod_id      = ps19.prod_id
      AND ps19.calendar_year = 2019
      AND ps20.calendar_year = 2020
JOIN    products AS pr ON pr.prod_id = ps19.prod_id
ORDER BY share_change DESC;