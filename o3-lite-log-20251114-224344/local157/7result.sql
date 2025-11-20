WITH volumes AS (
    /* 1. convert the text volume into a real number
          K  -> thousands
          M  -> millions
          -  -> 0                                         */
    SELECT
        ticker,
        market_date,
        CASE
            WHEN volume = '-'          THEN 0
            WHEN volume LIKE '%K'      THEN CAST(REPLACE(volume,'K','') AS REAL) * 1000
            WHEN volume LIKE '%M'      THEN CAST(REPLACE(volume,'M','') AS REAL) * 1000000
            WHEN volume LIKE '%B'      THEN CAST(REPLACE(volume,'B','') AS REAL) * 1000000000
            ELSE CAST(volume AS REAL)
        END                                                     AS volume_numeric,
        /* turn DD-MM-YYYY into an integer YYYYMMDD for easy ordering */
        CAST(substr(market_date,7,4) || substr(market_date,4,2) || substr(market_date,1,2)
             AS INTEGER)                                         AS date_key
    FROM bitcoin_prices
),
target_days AS (
    /* 2. keep only the days we need: 1-10 Aug 2021                */
    SELECT *
    FROM   volumes
    WHERE  date_key BETWEEN 20210801 AND 20210810
),
with_prev AS (
    /* 3. pull the most recent NON-ZERO volume before the current day */
    SELECT
        t.ticker,
        t.market_date,
        t.volume_numeric,
        (
            SELECT v.volume_numeric
            FROM   volumes v
            WHERE  v.ticker   = t.ticker
              AND  v.date_key < t.date_key
              AND  v.volume_numeric <> 0
            ORDER BY v.date_key DESC
            LIMIT 1
        )                                                        AS prev_volume
    FROM target_days t
)
SELECT
    ticker,
    market_date,
    volume_numeric          AS current_volume,
    prev_volume,
    CASE
        WHEN prev_volume IS NULL OR prev_volume = 0 THEN NULL
        ELSE ROUND( (volume_numeric - prev_volume) * 100.0 / prev_volume, 4)
    END                     AS pct_change_pct
FROM   with_prev
ORDER BY
    ticker,
    CAST(substr(market_date,7,4) || substr(market_date,4,2) || substr(market_date,1,2)
         AS INTEGER);