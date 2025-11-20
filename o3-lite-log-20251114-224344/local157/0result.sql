WITH parsed AS (
    /* convert the text volume to a numeric value
       “K” → thousands, “M” → millions, “-” → zero
       and turn the dd-mm-yyyy market_date into yyyy-mm-dd for easy comparison */
    SELECT
        ticker,
        substr(market_date,7,4)||'-'||substr(market_date,4,2)||'-'||substr(market_date,1,2) AS market_date_iso,
        CASE
            WHEN volume = '-'              THEN 0
            WHEN volume LIKE '%K'          THEN CAST(REPLACE(volume,'K','') AS REAL) * 1000
            WHEN volume LIKE '%M'          THEN CAST(REPLACE(volume,'M','') AS REAL) * 1000000
            ELSE CAST(volume AS REAL)
        END                                                   AS volume_num
    FROM bitcoin_prices
),
target_days AS (
    /* rows we need the % change for (1–10 Aug 2021) */
    SELECT *
    FROM parsed
    WHERE market_date_iso BETWEEN '2021-08-01' AND '2021-08-10'
),
calc AS (
    /* find the most recent earlier NON-ZERO volume for each (ticker, day) */
    SELECT
        t.ticker,
        t.market_date_iso,
        t.volume_num                                                     AS current_volume,
        (
            SELECT p.volume_num
            FROM parsed p
            WHERE p.ticker = t.ticker
              AND p.market_date_iso < t.market_date_iso
              AND p.volume_num <> 0
            ORDER BY p.market_date_iso DESC
            LIMIT 1
        )                                                               AS previous_volume
    FROM target_days t
)
SELECT
    ticker,
    market_date_iso        AS market_date,
    ROUND(current_volume,4) AS current_volume,
    ROUND(previous_volume,4) AS previous_volume,
    CASE
        WHEN previous_volume IS NULL THEN NULL
        ELSE ROUND((current_volume - previous_volume) * 100.0 / previous_volume,4)
    END                           AS pct_change_volume
FROM calc
ORDER BY ticker, market_date_iso;