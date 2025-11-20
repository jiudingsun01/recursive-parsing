WITH france_customers AS (
    SELECT c.cust_id
    FROM customers  c
    JOIN countries  co ON c.country_id = co.country_id
    WHERE co.country_name = 'France'
),
-- 1.  France‐only sales that satisfy the promo / channel filters
sales_base AS (
    SELECT s.prod_id,
           s.time_id,
           s.amount_sold
    FROM   sales       s
    JOIN   france_customers fc ON s.cust_id  = fc.cust_id
    JOIN   promotions  p  ON s.promo_id   = p.promo_id
    JOIN   channels    ch ON s.channel_id = ch.channel_id
    WHERE  p.promo_total_id    = 1     -- required promotions
      AND  ch.channel_total_id = 1     -- required channels
),
-- 2.  Aggregate 2019 & 2020 monthly sales per product
sales_monthly AS (
    SELECT sb.prod_id,
           t.calendar_year  AS yr,
           t.calendar_month_number AS mn,
           SUM(sb.amount_sold)     AS amt
    FROM   sales_base sb
    JOIN   times t ON sb.time_id = t.time_id
    WHERE  t.calendar_year IN (2019, 2020)
    GROUP  BY sb.prod_id, t.calendar_year, t.calendar_month_number
),
-- 3.  Put 2019 & 2020 side-by-side
pivot AS (
    SELECT prod_id,
           mn,
           MAX(CASE WHEN yr = 2019 THEN amt END) AS amt_2019,
           MAX(CASE WHEN yr = 2020 THEN amt END) AS amt_2020
    FROM   sales_monthly
    GROUP  BY prod_id, mn
),
-- 4.  Compute growth rate & 2021 projection (local currency)
projection AS (
    SELECT prod_id,
           mn,
           COALESCE(amt_2020,0) * 
           (1 + CASE 
                   WHEN amt_2019 IS NULL OR amt_2019 = 0 
                        THEN 0
                   ELSE (amt_2020 - amt_2019) * 1.0 / amt_2019
                END)                           AS proj_2021_local
    FROM   pivot
),
-- 5.  Convert projections to USD with 2021 exchange rates
projection_usd AS (
    SELECT pr.mn,
           pr.prod_id,
           pr.proj_2021_local * cu.to_us AS proj_2021_usd
    FROM   projection pr
    JOIN   currency   cu
           ON cu.country = 'France'
          AND cu.year    = 2021
          AND cu.month   = pr.mn
)
-- 6.  Average projected 2021 USD sales per month
SELECT   mn  AS month,
         ROUND(AVG(proj_2021_usd),4) AS avg_projected_sales_usd
FROM     projection_usd
GROUP BY mn
ORDER BY mn;