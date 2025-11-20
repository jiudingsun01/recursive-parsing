WITH france AS (
    SELECT country_id
    FROM countries
    WHERE lower(country_name) = 'france'
), 

sales_fr AS (      -- sales in France, only desired promos & channels, years 2019-2020
    SELECT 
        s.prod_id,
        strftime('%m', t.time_id) * 1          AS month_num,   -- convert to integer 1-12
        t.calendar_year                        AS year_num,
        s.amount_sold                          AS amount_sold
    FROM sales            AS s
    JOIN customers        AS c   ON c.cust_id      = s.cust_id
    JOIN france           AS f   ON c.country_id   = f.country_id
    JOIN promotions       AS p   ON p.promo_id     = s.promo_id
    JOIN channels         AS ch  ON ch.channel_id  = s.channel_id
    JOIN times            AS t   ON t.time_id      = s.time_id
    WHERE p.promo_total_id   = 1
      AND ch.channel_total_id = 1
      AND t.calendar_year IN (2019, 2020)
), 

agg AS (            -- monthly totals per product for each year
    SELECT
        prod_id,
        month_num,
        year_num,
        SUM(amount_sold) AS total_amount
    FROM sales_fr
    GROUP BY prod_id, month_num, year_num
), 

pivot AS (          -- 2019 vs 2020 side-by-side
    SELECT
        a19.prod_id,
        a19.month_num,
        a19.total_amount AS amt_2019,
        a20.total_amount AS amt_2020
    FROM agg a19
    JOIN agg a20
         ON a20.prod_id   = a19.prod_id
        AND a20.month_num = a19.month_num
        AND a20.year_num  = 2020
    WHERE a19.year_num = 2019
      AND a19.total_amount > 0          -- avoid division by zero
), 

proj_local AS (     -- project 2021 amount in local currency
    SELECT
        prod_id,
        month_num,
        (2 * amt_2020 - amt_2019) AS projected_2021_local
    FROM pivot
), 

proj_usd AS (       -- convert projection to USD with 2021 FX rates
    SELECT
        p.month_num,
        p.projected_2021_local * cu.to_us AS projected_2021_usd
    FROM proj_local p
    JOIN currency cu
         ON  cu.country = 'France'
         AND cu.year    = 2021
         AND cu.month   = p.month_num
)

SELECT
    month_num                      AS month,
    ROUND(AVG(projected_2021_usd), 4) AS avg_projected_sales_usd
FROM proj_usd
GROUP BY month_num
ORDER BY month_num;