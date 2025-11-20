WITH buy_txns AS (   -- 1.  Join transactions to members and daily BTC prices
    SELECT
        m.region,
        CAST(SUBSTR(t."txn_date", 7, 4) AS INTEGER)    AS yr,
        t.quantity,
        p.price,
        t.quantity * p.price                           AS amount_usd
    FROM   bitcoin_transactions            AS t
    JOIN   bitcoin_members                 AS m ON m.member_id = t.member_id
    JOIN   bitcoin_prices                  AS p
           ON  p.ticker      = t.ticker
           AND p.market_date = t.txn_date          -- dates are in the same dd-mm-yyyy text format
    WHERE  t.ticker   = 'BTC'
      AND  t.txn_type = 'BUY'
),

region_year AS (      -- 2.  yearly totals and average purchase price
    SELECT
        region,
        yr                                            AS year,
        SUM(amount_usd)              AS total_spent,
        SUM(quantity)                AS total_qty,
        SUM(amount_usd) / SUM(quantity)  AS avg_price
    FROM   buy_txns
    GROUP  BY region, yr
),

calc AS (             -- 3.  work out first-year flag and prior year price
    SELECT
        ry.*,
        ROW_NUMBER() OVER (PARTITION BY region ORDER BY year)                AS rn,
        LAG(ry.avg_price) OVER (PARTITION BY region ORDER BY year)           AS prev_avg_price
    FROM   region_year  ry
),

filtered AS (         -- 4.  remove each region’s first year
    SELECT
        region,
        year,
        avg_price,
        prev_avg_price
    FROM   calc
    WHERE  rn > 1
),

ranked AS (           -- 5.  rank regions within each calendar year
    SELECT
        year,
        region,
        avg_price,
        RANK() OVER (PARTITION BY year ORDER BY avg_price DESC)  AS region_rank,
        CASE
            WHEN prev_avg_price IS NOT NULL
                 THEN (avg_price - prev_avg_price) * 100.0 / prev_avg_price
        END AS pct_change
    FROM   filtered
)

-- 6.  final ordered result
SELECT
    year,
    region,
    ROUND(avg_price, 4)        AS average_purchase_price,
    region_rank,
    ROUND(pct_change, 4)       AS pct_change
FROM   ranked
ORDER  BY year,
          region_rank;