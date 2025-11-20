WITH cleaned AS (
    /* -------------------------------------------------------------------
       1. Convert the text based “market_date” to ISO format (YYYY-MM-DD)
          so it can be ordered chronologically.
       2. Transform the “volume” column into a pure numeric value:
            • ‘K’  →  * 1 000
            • ‘M’  →  * 1 000 000
            • ‘-’  →  0
       ------------------------------------------------------------------- */
    SELECT
        ticker,
        market_date,
        substr(market_date, 7, 4) || '-' ||         -- year
        substr(market_date, 4, 2) || '-' ||         -- month
        substr(market_date, 1, 2)       AS iso_date,
        CASE
            WHEN volume = '-'             THEN 0
            WHEN volume LIKE '%K'         THEN CAST(REPLACE(volume, 'K', '') AS REAL) * 1000
            WHEN volume LIKE '%M'         THEN CAST(REPLACE(volume, 'M', '') AS REAL) * 1000000
            ELSE                                CAST(volume AS REAL)
        END AS volume_num
    FROM bitcoin_prices
),
/* -------------------------------------------------------------------------
   For every day, fetch the most recent NON-ZERO volume that occurred
   strictly before the current day for the same ticker.
   ------------------------------------------------------------------------- */
with_prev AS (
    SELECT
        c.*,
        (
            SELECT p.volume_num
            FROM   cleaned p
            WHERE  p.ticker      = c.ticker
              AND  p.volume_num  <> 0                -- ignore zero volumes
              AND  p.iso_date    <  c.iso_date
            ORDER BY p.iso_date DESC
            LIMIT 1
        ) AS prev_volume
    FROM cleaned c
)
/* -------------------------------------------------------------------------
   Calculate the day-over-day percentage change in trading volume.
   ------------------------------------------------------------------------- */
SELECT
    ticker,
    iso_date                           AS market_date,
    ROUND(
        CASE
            WHEN prev_volume IS NOT NULL AND prev_volume <> 0
            THEN ( (volume_num - prev_volume) / prev_volume ) * 100
        END
    , 4)                               AS volume_pct_change
FROM   with_prev
WHERE  iso_date BETWEEN '2021-08-01' AND '2021-08-10'
ORDER BY ticker, iso_date;