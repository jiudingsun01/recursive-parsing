WITH btc_purchases AS (          -- 1.  All BTC “BUY” transactions with a price attached
    SELECT
        bt.member_id,
        bm.region,
        bt.txn_date,
        CAST(substr(bt.txn_date, -4) AS INTEGER)  AS txn_year,
        bt.quantity,
        bp.price,
        bt.quantity * bp.price                    AS amount_spent
    FROM   bitcoin_transactions  bt
    JOIN   bitcoin_members       bm  ON bt.member_id = bm.member_id
    JOIN   bitcoin_prices        bp  ON bt.ticker      = bp.ticker
                                     AND bt.txn_date   = bp.market_date
    WHERE  bt.ticker   = 'BTC'
      AND  bt.txn_type = 'BUY'
), 
yearly_region_totals AS (        -- 2.  Annual totals and average purchase price
    SELECT
        region,
        txn_year                                        AS year,
        SUM(amount_spent)                               AS total_spent,
        SUM(quantity)                                   AS total_qty,
        SUM(amount_spent) * 1.0 / SUM(quantity)         AS avg_price
    FROM   btc_purchases
    GROUP  BY region, txn_year
), 
exclude_first_year AS (         -- 3.  Remove the first-ever year for every region
    SELECT  y.*
    FROM    yearly_region_totals y
    JOIN   (SELECT region, MIN(year) AS first_year
            FROM   yearly_region_totals
            GROUP  BY region) f
      ON    y.region = f.region
    WHERE   y.year  > f.first_year
), 
ranked AS (                      -- 4.  Rank regions by yearly average price
    SELECT
        region,
        year,
        avg_price,
        RANK() OVER (PARTITION BY year ORDER BY avg_price DESC)              AS region_rank,
        LAG(avg_price) OVER (PARTITION BY region ORDER BY year)              AS prev_avg_price
    FROM   exclude_first_year
)
SELECT
    region,
    year,
    ROUND(avg_price, 4)                               AS avg_price,
    region_rank,
    ROUND( (avg_price - prev_avg_price) * 100.0 / prev_avg_price, 4) 
                                                      AS pct_change_vs_prev_year
FROM   ranked
ORDER  BY year, region_rank;