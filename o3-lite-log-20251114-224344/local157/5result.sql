WITH parsed AS (
    SELECT
        ticker,
        market_date,
        /* convert DD-MM-YYYY → YYYY-MM-DD for easy comparison/sorting */
        strftime(
            '%Y-%m-%d',
            substr(market_date, 7, 4) || '-' || substr(market_date, 4, 2) || '-' || substr(market_date, 1, 2)
        )            AS market_dt,
        /* convert the volume text to a numeric value */
        CASE
            WHEN volume = '-'                        THEN 0
            WHEN volume LIKE '%K'                    THEN CAST(REPLACE(volume, 'K', '') AS REAL) * 1000
            WHEN volume LIKE '%M'                    THEN CAST(REPLACE(volume, 'M', '') AS REAL) * 1000000
            ELSE CAST(volume AS REAL)
        END                                         AS volume_val
    FROM bitcoin_prices
    /* keep only the required date range */
    WHERE strftime(
              '%Y-%m-%d',
              substr(market_date, 7, 4) || '-' || substr(market_date, 4, 2) || '-' || substr(market_date, 1, 2)
          )
          BETWEEN '2021-08-01' AND '2021-08-10'
),
add_prev AS (
    SELECT
        p.*,
        /* previous non-zero volume for the same ticker */
        (
            SELECT volume_val
            FROM parsed p2
            WHERE p2.ticker = p.ticker
              AND p2.market_dt < p.market_dt
              AND p2.volume_val > 0
            ORDER BY p2.market_dt DESC
            LIMIT 1
        ) AS prev_volume
    FROM parsed p
)
SELECT
    ticker,
    market_dt                AS market_date,
    volume_val               AS current_volume,
    prev_volume,
    ROUND(
        CASE
            WHEN prev_volume IS NOT NULL AND prev_volume <> 0
            THEN ( (volume_val - prev_volume) * 100.0 ) / prev_volume
        END,
        4
    )                       AS pct_change
FROM add_prev
ORDER BY ticker, market_dt;