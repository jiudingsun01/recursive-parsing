WITH parsed AS (
    /* 1. Transform the text volume and date columns */
    SELECT
        ticker,
        -- convert DD-MM-YYYY text to proper date so we can sort/filter
        date(substr(market_date,7,4)||'-'||substr(market_date,4,2)||'-'||substr(market_date,1,2)) AS mdate,
        -- convert the text volume into a pure numeric (units = coins)
        CASE
            WHEN volume = '-'                      THEN 0
            WHEN volume LIKE '%K'                  THEN CAST(REPLACE(REPLACE(volume,'K',''),',','') AS REAL) * 1000
            WHEN volume LIKE '%M'                  THEN CAST(REPLACE(REPLACE(volume,'M',''),',','') AS REAL) * 1000000
            ELSE CAST(REPLACE(volume,',','') AS REAL)
        END AS volume_num
    FROM bitcoin_prices
),
with_prev AS (
    /* 2. For every record, pull the most-recent PRIOR non-zero volume for that ticker */
    SELECT
        p1.ticker,
        p1.mdate,
        p1.volume_num,
        (
            SELECT p2.volume_num
            FROM parsed AS p2
            WHERE p2.ticker = p1.ticker
              AND p2.mdate  < p1.mdate
              AND p2.volume_num <> 0
            ORDER BY p2.mdate DESC
            LIMIT 1
        ) AS prev_volume
    FROM parsed AS p1
)
SELECT
    ticker,
    strftime('%Y-%m-%d', mdate)        AS market_date,
    volume_num                         AS volume,
    CASE 
        WHEN prev_volume IS NULL THEN NULL
        ELSE ROUND((volume_num - prev_volume) * 100.0 / prev_volume, 4)
    END                                 AS pct_change_volume
FROM with_prev
WHERE mdate BETWEEN '2021-08-01' AND '2021-08-10'
ORDER BY ticker, mdate;