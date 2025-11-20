WITH france_customers AS (
    SELECT c.cust_id
    FROM customers AS c
    JOIN countries AS co
      ON c.country_id = co.country_id
    WHERE co.country_name = 'France'
),
filtered_sales AS (
    /* monthly sales per product for 2019 and 2020, France only,
       restricted to qualifying promotions and channels            */
    SELECT
        s.prod_id,
        t.calendar_year  AS year,
        t.calendar_month_number AS month,
        SUM(s.amount_sold) AS amount
    FROM sales AS s
    JOIN france_customers AS fc
      ON s.cust_id = fc.cust_id
    JOIN times AS t
      ON s.time_id = t.time_id
    JOIN promotions AS p
      ON s.promo_id = p.promo_id
    JOIN channels AS ch
      ON s.channel_id = ch.channel_id
    WHERE p.promo_total_id   = 1
      AND ch.channel_total_id = 1
      AND t.calendar_year IN (2019, 2020)
    GROUP BY s.prod_id, t.calendar_year, t.calendar_month_number
),
data2019 AS (
    SELECT * FROM filtered_sales WHERE year = 2019
),
data2020 AS (
    SELECT * FROM filtered_sales WHERE year = 2020
),
growth AS (
    /* growth rate from 2019 → 2020 for each product & month */
    SELECT
        d19.prod_id,
        d19.month,
        d19.amount AS amt2019,
        d20.amount AS amt2020,
        (d20.amount - d19.amount) * 1.0 / d19.amount AS growth_rate
    FROM data2019 AS d19
    JOIN data2020 AS d20
      ON d19.prod_id = d20.prod_id
     AND d19.month   = d20.month
    WHERE d19.amount <> 0
),
projected2021_local AS (
    /* apply growth rate to 2020 amounts to project 2021 sales (local currency) */
    SELECT
        prod_id,
        month,
        amt2020 * (1 + growth_rate) AS projected_amount_local
    FROM growth
),
projected2021_usd AS (
    /* convert projected 2021 sales to USD using 2021 exchange rates */
    SELECT
        p.month,
        p.prod_id,
        p.projected_amount_local * COALESCE(cu.to_us, 1) AS projected_usd
    FROM projected2021_local AS p
    LEFT JOIN currency AS cu
           ON cu.country = 'France'
          AND cu.year    = 2021
          AND cu.month   = p.month
),
monthly_average AS (
    /* average projected USD sales per month across products */
    SELECT
        month,
        AVG(projected_usd) AS avg_projected_monthly_sales_usd
    FROM projected2021_usd
    GROUP BY month
)
SELECT
    month AS calendar_month_number,
    ROUND(avg_projected_monthly_sales_usd, 4) AS average_projected_monthly_sales_usd
FROM monthly_average
ORDER BY month;