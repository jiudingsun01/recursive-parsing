WITH btc_trx AS (                 -- 1.  keep only BTC BUY transactions and attach price & region
    SELECT
        bt.txn_id,
        bm.region,
        CAST(substr(bt.txn_date, -4) AS INTEGER)     AS txn_year,
        bt.quantity,
        bp.price,
        bt.quantity * bp.price                      AS spend
    FROM bitcoin_transactions      AS bt
    JOIN bitcoin_members           AS bm ON bt.member_id = bm.member_id
    JOIN bitcoin_prices            AS bp
         ON  bt.ticker = bp.ticker            -- must be ‘BTC’ in both tables
         AND bt.txn_date = bp.market_date
    WHERE bt.ticker   = 'BTC'
      AND bt.txn_type = 'BUY'
),

agg AS (                          -- 2.  yearly totals and average purchase price
    SELECT
        region,
        txn_year  AS year,
        SUM(quantity)            AS total_qty,
        SUM(spend)               AS total_spent,
        SUM(spend) * 1.0 / SUM(quantity)  AS avg_purchase_price
    FROM btc_trx
    GROUP BY region, txn_year
),

filtered AS (                     -- 3.  remove the first-ever year for every region
    SELECT a.*
    FROM   agg a
    JOIN  (SELECT region, MIN(year) AS first_year
           FROM agg
           GROUP BY region) f
          ON a.region = f.region
    WHERE  a.year > f.first_year
),

ranked AS (                       -- 4.  rank regions by yearly average purchase price
    SELECT
        region,
        year,
        avg_purchase_price,
        DENSE_RANK() OVER (PARTITION BY year ORDER BY avg_purchase_price DESC) AS region_rank,
        LAG(avg_purchase_price) OVER (PARTITION BY region ORDER BY year)       AS prev_avg_price
    FROM   filtered
),

final AS (                        -- 5.  compute annual % change in cost
    SELECT
        region,
        year,
        ROUND(avg_purchase_price, 4)                                     AS avg_purchase_price,
        region_rank,
        ROUND( (avg_purchase_price - prev_avg_price) * 100.0
               / prev_avg_price, 4)                                      AS annual_pct_change
    FROM   ranked
)

SELECT *
FROM   final
ORDER  BY year, region_rank;