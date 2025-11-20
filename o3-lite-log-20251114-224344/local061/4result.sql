WITH filtered_sales AS (
    SELECT
        s.prod_id,
        t.calendar_year  AS year,
        t.calendar_month_number AS month,
        s.amount_sold
    FROM sales       AS s
    JOIN times       AS t  ON s.time_id   = t.time_id
    JOIN customers   AS cu ON s.cust_id   = cu.cust_id
    JOIN countries   AS co ON cu.country_id = co.country_id
    JOIN promotions  AS pr ON s.promo_id  = pr.promo_id
    JOIN channels    AS ch ON s.channel_id = ch.channel_id
    WHERE co.country_name = 'France'
      AND pr.promo_total_id   = 1
      AND ch.channel_total_id = 1
      AND t.calendar_year IN (2019, 2020)
),
agg_sales AS (
    SELECT
        prod_id,
        year,
        month,
        SUM(amount_sold) AS total_sales
    FROM filtered_sales
    GROUP BY prod_id, year, month
),
sales_2019 AS (
    SELECT prod_id, month, total_sales AS sales_2019
    FROM agg_sales
    WHERE year = 2019
),
sales_2020 AS (
    SELECT prod_id, month, total_sales AS sales_2020
    FROM agg_sales
    WHERE year = 2020
),
growth AS (
    SELECT
        s20.prod_id,
        s20.month,
        s19.sales_2019,
        s20.sales_2020,
        (s20.sales_2020 - s19.sales_2019) * 1.0 / s19.sales_2019 AS growth_rate
    FROM sales_2020 AS s20
    JOIN sales_2019 AS s19
      ON s20.prod_id = s19.prod_id
     AND s20.month   = s19.month
    WHERE s19.sales_2019 > 0                 -- avoid divide-by-zero
),
projection_2021 AS (
    SELECT
        prod_id,
        month,
        sales_2020 * (1 + growth_rate) AS projected_2021_local
    FROM growth
),
projection_usd AS (
    SELECT
        p.prod_id,
        p.month,
        p.projected_2021_local * c.to_us AS projected_2021_usd
    FROM projection_2021 AS p
    JOIN currency      AS c
      ON c.country = 'France'
     AND c.year    = 2021
     AND c.month   = p.month
)
SELECT
    month,
    ROUND(AVG(projected_2021_usd), 4) AS avg_projected_sales_usd
FROM projection_usd
GROUP BY month
ORDER BY month;