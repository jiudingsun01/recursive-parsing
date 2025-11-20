/* -------------------------------------------------------------
Annual average purchase price per Bitcoin by region
– excludes each region’s first available year
– ranks regions each year by average purchase price (highest = 1)
– shows the YoY % change in average purchase price for every region
--------------------------------------------------------------*/

WITH btc_purchases AS (      -- all BTC “BUY” transactions with their daily USD price
    SELECT
        bm.region,
        bt.txn_date,
        CAST(SUBSTR(bt.txn_date, -4) AS INTEGER)          AS txn_year,
        bt.quantity,
        bt.percentage_fee,
        bp.price                                           -- daily BTC price in USD
    FROM bitcoin_transactions       AS bt
    JOIN bitcoin_members            AS bm ON bt.member_id = bm.member_id
    JOIN bitcoin_prices             AS bp
         ON  bp.ticker      = bt.ticker
         AND bp.market_date = bt.txn_date                 -- same calendar date
    WHERE bt.ticker   = 'BTC'
      AND bt.txn_type = 'BUY'
),

region_year_avg AS (          -- yearly cost / qty for each region
    SELECT
        region,
        txn_year                               AS year,
        SUM(quantity * price * (1 + percentage_fee/100.0))        AS total_cost,
        SUM(quantity)                                              AS total_qty,
        SUM(quantity * price * (1 + percentage_fee/100.0))
        / SUM(quantity)                             AS avg_purchase_price
    FROM btc_purchases
    GROUP BY region, txn_year
),

lagged AS (                    -- attach previous-year avg for each region
    SELECT
        region,
        year,
        avg_purchase_price,
        LAG(avg_purchase_price) OVER (PARTITION BY region ORDER BY year) AS prev_year_price
    FROM region_year_avg
),

filtered AS (                  -- drop the first year for every region
    SELECT *
    FROM   lagged
    WHERE  prev_year_price IS NOT NULL
),

ranked AS (                    -- rank regions by average purchase price each year
    SELECT
        year,
        region,
        ROUND(avg_purchase_price, 4) AS avg_purchase_price,
        RANK() OVER (PARTITION BY year ORDER BY avg_purchase_price DESC) AS region_rank,
        ROUND(
            (avg_purchase_price - prev_year_price) * 100.0 / prev_year_price,
            4
        ) AS pct_change_vs_prev_year
    FROM filtered
)

SELECT
    year,
    region,
    avg_purchase_price,
    region_rank,
    pct_change_vs_prev_year
FROM   ranked
ORDER  BY year,
          region_rank,
          region;