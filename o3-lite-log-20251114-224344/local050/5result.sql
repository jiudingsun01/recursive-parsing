WITH monthly_sales AS (
    /* 1.  Monthly sales totals for France in 2019-2020 (required channel & promo) */
    SELECT
        CAST(strftime('%Y', s.time_id) AS INTEGER)     AS yr ,
        CAST(strftime('%m', s.time_id) AS INTEGER)     AS mn ,
        SUM(s.amount_sold)                             AS total_local
    FROM   sales              AS s
    JOIN   customers          AS c  ON s.cust_id   = c.cust_id
    JOIN   countries          AS co ON c.country_id = co.country_id
    JOIN   channels           AS ch ON s.channel_id = ch.channel_id
    JOIN   promotions         AS p  ON s.promo_id   = p.promo_id
    WHERE  co.country_name  = 'France'
      AND  ch.channel_total_id = 1      /* required channel */
      AND  p.promo_total_id    = 1      /* required promotion */
      AND  CAST(strftime('%Y', s.time_id) AS INTEGER) IN (2019, 2020)
    GROUP BY yr , mn
),
base_vs_next AS (
    /* 2.  Put 2019 and 2020 side-by-side per month */
    SELECT
        mn                                                          ,
        SUM(CASE WHEN yr = 2019 THEN total_local END) AS tot_2019   ,
        SUM(CASE WHEN yr = 2020 THEN total_local END) AS tot_2020
    FROM monthly_sales
    GROUP BY mn
),
project_2021 AS (
    /* 3.  Project 2021 = 2020 * (1 + growth rate 19→20)  */
    SELECT
        mn ,
        CASE
            WHEN tot_2019 IS NOT NULL 
             AND tot_2019 <> 0 
             AND tot_2020 IS NOT NULL
            THEN tot_2020 * (1.0 + (tot_2020 - tot_2019) / tot_2019)
        END AS proj_local
    FROM base_vs_next
),
proj_usd AS (
    /* 4.  Convert the projection to USD with 2021 FX rate              */
    SELECT
        p.mn ,
        p.proj_local * curr.to_us AS proj_usd
    FROM   project_2021      AS p
    LEFT   JOIN currency     AS curr
           ON curr.country = 'France'
          AND curr.year     = 2021
          AND curr.month    = p.mn
    WHERE  p.proj_local IS NOT NULL
),
ordered_vals AS (
    /* 5.  Order the 2021 monthly projections for median calculation */
    SELECT
        proj_usd ,
        ROW_NUMBER() OVER (ORDER BY proj_usd)        AS rn ,
        COUNT(*)  OVER ()                            AS cnt
    FROM proj_usd
)
/* 6.  Median of the average monthly projected sales in USD */
SELECT
    CASE
        WHEN cnt % 2 = 1
             THEN (SELECT proj_usd FROM ordered_vals WHERE rn = (cnt+1)/2)
        ELSE
             (SELECT AVG(proj_usd) FROM ordered_vals 
              WHERE rn IN (cnt/2, cnt/2 + 1))
    END AS median_avg_monthly_projected_sales_usd
FROM ordered_vals
LIMIT 1;