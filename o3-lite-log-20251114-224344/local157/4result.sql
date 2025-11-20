WITH parsed AS (
    /* 1.  Convert the text volume into a numeric value
          and re-format the date for easy comparison   */
    SELECT
        ticker,
        printf('%s-%s-%s',
               substr(market_date, 7, 4),   /* year   */
               substr(market_date, 4, 2),   /* month  */
               substr(market_date, 1, 2)    /* day    */) AS market_date_iso,
        CASE
            WHEN volume = '-'            THEN 0
            WHEN volume LIKE '%K'        THEN CAST(REPLACE(volume,'K','') AS REAL) * 1000
            WHEN volume LIKE '%M'        THEN CAST(REPLACE(volume,'M','') AS REAL) * 1000000
            ELSE CAST(volume AS REAL)
        END                                                     AS volume_num
    FROM bitcoin_prices
),
/* 2.  Keep only the dates we need (Aug 1 – Aug 10, 2021)       */
filtered AS (
    SELECT *
    FROM parsed
    WHERE market_date_iso BETWEEN '2021-08-01' AND '2021-08-10'
),
/* 3.  Find the most recent previous NON-ZERO volume            */
with_prev AS (
    SELECT
        f.*,
        (
            SELECT p.volume_num
            FROM parsed p
            WHERE p.ticker = f.ticker
              AND p.volume_num > 0                     -- skip zero volumes
              AND p.market_date_iso < f.market_date_iso
            ORDER BY p.market_date_iso DESC
            LIMIT 1
        ) AS prev_volume
    FROM filtered f
)
/* 4.  Calculate the percentage change                         */
SELECT
    ticker,
    market_date_iso  AS market_date,
    volume_num       AS volume,
    CASE
        WHEN prev_volume IS NULL OR prev_volume = 0
             THEN NULL
        ELSE ROUND((volume_num - prev_volume) * 100.0 / prev_volume, 4)
    END                   AS percentage_change
FROM with_prev
ORDER BY ticker, market_date;