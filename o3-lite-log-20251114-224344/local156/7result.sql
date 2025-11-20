WITH buy_txn AS (
    -- 1. keep only BTC buy transactions and extract year from the txn_date (dd-mm-yyyy)
    SELECT  t.txn_id,
            t.member_id,
            t.ticker,
            t.txn_date,
            CAST(substr(t.txn_date, 7, 4) AS INTEGER)        AS calendar_year,
            t.quantity
    FROM    bitcoin_transactions t
    WHERE   UPPER(t.txn_type) = 'BUY'
      AND   t.ticker = 'BTC'
), txn_prc_region AS (
    -- 2. attach region and daily USD price
    SELECT  b.calendar_year,
            m.region,
            b.quantity,
            p.price
    FROM    buy_txn            AS b
    JOIN    bitcoin_members    AS m  ON b.member_id = m.member_id
    JOIN    bitcoin_prices     AS p  ON p.ticker = b.ticker
                                    AND p.market_date = b.txn_date          -- both in dd-mm-yyyy
), yr_reg_agg AS (
    -- 3. yearly spend, quantity and average purchase price per region
    SELECT  region,
            calendar_year,
            SUM(price * quantity)                        AS total_spent,
            SUM(quantity)                                AS total_qty,
            SUM(price * quantity) / SUM(quantity)        AS avg_purchase_price
    FROM    txn_prc_region
    GROUP BY region, calendar_year
), add_prev AS (
    -- 4. bring previous-year price to calculate % change
    SELECT  region,
            calendar_year,
            avg_purchase_price,
            LAG(avg_purchase_price) OVER (PARTITION BY region
                                           ORDER BY calendar_year) AS prev_price
    FROM    yr_reg_agg
), excl_first AS (
    -- 5. drop a region’s first year
    SELECT  *
    FROM    add_prev a
    WHERE   calendar_year >
            ( SELECT MIN(calendar_year)
              FROM   yr_reg_agg r
              WHERE  r.region = a.region )
), ranked AS (
    -- 6. rank regions each year by average purchase price (highest = rank 1)
    SELECT  calendar_year,
            region,
            ROUND(avg_purchase_price, 4)                     AS avg_purchase_price,
            RANK() OVER (PARTITION BY calendar_year
                         ORDER BY avg_purchase_price DESC)   AS region_rank,
            ROUND( (avg_purchase_price - prev_price) * 100.0 / prev_price, 4)
                                                            AS pct_change_vs_prev_year
    FROM    excl_first
)
-- 7. final ordered result
SELECT  calendar_year           AS year,
        region,
        avg_purchase_price,
        region_rank,
        pct_change_vs_prev_year
FROM    ranked
ORDER BY year, region_rank, region;