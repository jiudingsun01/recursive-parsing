WITH txns AS (   /* 1.  Match each BTC BUY transaction with its daily USD price */
    SELECT
        m.region,
        CAST(substr(t."txn_date", 7, 4) AS INTEGER)     AS yr,
        t.quantity                                       AS qty,
        p.price                                          AS usd_px,
        t.quantity * p.price                             AS usd_spent
    FROM "bitcoin_transactions"  AS t
    JOIN "bitcoin_members"       AS m  ON m.member_id  = t.member_id
    JOIN "bitcoin_prices"        AS p  ON p.ticker     = t.ticker
                                      AND p.market_date = t."txn_date"
    WHERE t.ticker   = 'BTC'
      AND t.txn_type = 'BUY'
),
yr_region_stats AS (     /* 2.  Annual totals and avg purchase price per BTC */
    SELECT
        region,
        yr                                                AS year,
        SUM(usd_spent)  AS total_spent,
        SUM(qty)        AS total_qty,
        SUM(usd_spent) * 1.0 / SUM(qty)  AS avg_price
    FROM txns
    GROUP BY region, yr
),
lagged AS (              /* 3.  Add previous-year average to compute % change */
    SELECT
        r.*,
        LAG(avg_price) OVER (PARTITION BY region ORDER BY year) AS prev_avg_price
    FROM yr_region_stats r
),
with_change AS (         /* 4.  Calculate YoY % change */
    SELECT
        region,
        year,
        avg_price,
        CASE 
            WHEN prev_avg_price IS NOT NULL 
            THEN (avg_price - prev_avg_price) * 100.0 / prev_avg_price
        END AS pct_change
    FROM lagged
),
valid_years AS (         /* 5.  Exclude the first year recorded for each region */
    SELECT c.*
    FROM   with_change      AS c
    JOIN  ( SELECT region, MIN(year) AS first_year
            FROM yr_region_stats
            GROUP BY region ) AS f
      ON  c.region = f.region
    WHERE c.year > f.first_year          -- remove each region’s first year
)
SELECT
    year,
    region,
    ROUND(avg_price, 4)          AS avg_purchase_price,
    RANK() OVER (PARTITION BY year ORDER BY avg_price DESC) AS region_rank,
    ROUND(pct_change, 4)         AS pct_change_percentage
FROM   valid_years
ORDER  BY year,
          region_rank;