WITH cleaned AS (
    /* 1. keep only the required 10 days and convert the text volume to a number */
    SELECT
        ticker,
        market_date,
        /* convert DD-MM-YYYY to an ISO date so it will sort correctly */
        substr(market_date,7,4) || '-' || substr(market_date,4,2) || '-' || substr(market_date,1,2) AS iso_date,
        CASE
            WHEN volume = '-'                          THEN 0
            WHEN volume LIKE '%K'                      THEN CAST(REPLACE(volume,'K','') AS REAL) * 1000
            WHEN volume LIKE '%M'                      THEN CAST(REPLACE(volume,'M','') AS REAL) * 1000000
            WHEN volume LIKE '%B'                      THEN CAST(REPLACE(volume,'B','') AS REAL) * 1000000000
            ELSE CAST(volume AS REAL)
        END AS volume_val
    FROM bitcoin_prices
    WHERE market_date BETWEEN '01-08-2021' AND '10-08-2021'
),
prev_vol AS (
    /* 2. for every day find the most recent, earlier, non-zero volume for that ticker */
    SELECT
        c1.*,
        (
            SELECT volume_val
            FROM cleaned c2
            WHERE c2.ticker = c1.ticker
              AND c2.iso_date < c1.iso_date            -- only look at previous days
              AND c2.volume_val <> 0                  -- ignore zero volumes
            ORDER BY c2.iso_date DESC
            LIMIT 1
        ) AS prev_volume
    FROM cleaned c1
)
SELECT
    ticker,
    market_date,
    -- percentage change using the previous non-zero volume
    CASE
        WHEN prev_volume IS NULL THEN NULL
        ELSE ROUND( (volume_val - prev_volume) * 100.0 / prev_volume , 4)
    END AS pct_change_volume
FROM prev_vol
ORDER BY
    ticker,
    iso_date;