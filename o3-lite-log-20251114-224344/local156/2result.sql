WITH tx AS (   /* 1. join BTC buy transactions with member regions and daily prices */
    SELECT
        bm.region,
        CAST(substr(bt.txn_date, 7, 4) AS INTEGER)               AS year,
        bt.quantity,
        bp.price,
        (bt.quantity * bp.price)                                 AS amount_spent
    FROM bitcoin_transactions          bt
    JOIN bitcoin_members               bm  ON bt.member_id = bm.member_id
    JOIN bitcoin_prices                bp  ON bp.ticker      = bt.ticker
                                          AND bp.market_date = bt.txn_date
    WHERE bt.ticker   = 'BTC'
      AND bt.txn_type = 'BUY'
),

region_year AS (   /* 2. annual averages per region  */
    SELECT
        region,
        year,
        SUM(amount_spent)                AS total_spent,
        SUM(quantity)                    AS total_qty,
        SUM(amount_spent) / SUM(quantity) AS avg_purchase_price
    FROM tx
    GROUP BY region, year
),

ranked AS (        /* 3. rank regions by average annual purchase price (highest = 1) */
    SELECT
        region,
        year,
        avg_purchase_price,
        DENSE_RANK() OVER (PARTITION BY year
                           ORDER BY avg_purchase_price DESC) AS region_rank
    FROM region_year
),

with_prev AS (     /* 4. bring in previous-year average to compute percentage change */
    SELECT
        r.*,
        LAG(avg_purchase_price) OVER (PARTITION BY region
                                      ORDER BY year) AS prev_avg_price
    FROM ranked r
)

SELECT
    region,
    year,
    ROUND(avg_purchase_price, 4)          AS avg_purchase_price,
    region_rank,
    ROUND( (avg_purchase_price - prev_avg_price) * 100.0 / prev_avg_price, 4)
                                          AS pct_change_vs_prev_year
FROM with_prev
WHERE prev_avg_price IS NOT NULL          /* exclude each region’s first recorded year */
ORDER BY year,
         region_rank;