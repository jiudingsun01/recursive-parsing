WITH buy_txn AS (  -- 1.  keep only BUY deals and attach the day-price
    SELECT
        bt.member_id,
        CAST(substr(bt.txn_date,7,4) AS INTEGER)     AS txn_year,     -- DD-MM-YYYY → YYYY
        bt.ticker,
        bt.quantity,
        bp.price,
        bt.quantity * bp.price                       AS spend
    FROM   bitcoin_transactions  bt
    JOIN   bitcoin_prices        bp
           ON  bt.ticker     = bp.ticker
           AND bt.txn_date   = bp.market_date        -- same dd-mm-yyyy text format
    WHERE  bt.txn_type = 'BUY'
),
region_year_totals AS (      -- 2.  aggregate $ spent and quantity by region & year
    SELECT
        bm.region,
        b.txn_year,
        SUM(b.spend)          AS total_spend,
        SUM(b.quantity)       AS total_qty
    FROM   buy_txn b
    JOIN   bitcoin_members bm
           ON b.member_id = bm.member_id
    GROUP  BY bm.region ,
            b.txn_year
),
avg_price AS (               -- 3.  calc average purchase price
    SELECT
        region,
        txn_year,
        total_spend,
        total_qty,
        total_spend * 1.0 / total_qty  AS avg_purchase_price
    FROM   region_year_totals
),
no_first_year AS (           -- 4. drop each region's first observed year
    SELECT a.*
    FROM   avg_price a
    JOIN  ( SELECT region, MIN(txn_year) AS first_year
            FROM   avg_price
            GROUP  BY region) f
      ON  a.region = f.region
    WHERE a.txn_year > f.first_year
),
rank_and_change AS (         -- 5. rank regions per year & calc YoY % change per region
    SELECT
        txn_year                              AS year,
        region,
        avg_purchase_price,
        RANK() OVER (PARTITION BY txn_year ORDER BY avg_purchase_price DESC)        AS region_rank,
        ROUND(
            (avg_purchase_price - LAG(avg_purchase_price) OVER (PARTITION BY region ORDER BY txn_year))
            * 100.0
            / LAG(avg_purchase_price) OVER (PARTITION BY region ORDER BY txn_year)
        , 4)                                                                         AS pct_change_vs_prev_year
    FROM   no_first_year
)
SELECT
    year,
    region,
    ROUND(avg_purchase_price, 4)  AS avg_purchase_price,
    region_rank,
    pct_change_vs_prev_year
FROM   rank_and_change
ORDER  BY year,
          region_rank;