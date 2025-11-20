WITH parsed_volumes AS (
    /* 1.  Convert the market_date to ISO format and
           turn every volume figure into an absolute number            */
    SELECT
        "ticker",
        "market_date",
        DATE(SUBSTR("market_date", 7, 4) || '-' ||
             SUBSTR("market_date", 4, 2) || '-' ||
             SUBSTR("market_date", 1, 2))           AS market_date_iso,
        CASE
            WHEN "volume" = '-'            THEN 0
            WHEN "volume" LIKE '%K'        THEN CAST(REPLACE("volume",'K','') AS REAL)*1000
            WHEN "volume" LIKE '%M'        THEN CAST(REPLACE("volume",'M','') AS REAL)*1000000
            ELSE                                    CAST("volume" AS REAL)
        END                                          AS volume_numeric
    FROM "bitcoin_prices"
),

prev_non_zero AS (
    /* 2.  For every (ticker, day) locate the most-recent
           earlier day whose volume ≠ 0                       */
    SELECT
        p1.*,
        (
            SELECT p2.volume_numeric
            FROM parsed_volumes p2
            WHERE p2.ticker = p1.ticker
              AND p2.market_date_iso < p1.market_date_iso
              AND p2.volume_numeric <> 0
            ORDER BY p2.market_date_iso DESC
            LIMIT 1
        )                                               AS prev_volume
    FROM parsed_volumes p1
),

filtered AS (
    /* 3.  Keep only the required window: 1–10 Aug 2021 */
    SELECT *
    FROM prev_non_zero
    WHERE market_date_iso BETWEEN '2021-08-01' AND '2021-08-10'
)

SELECT
    ticker,
    market_date_iso                AS market_date,
    volume_numeric                 AS volume,
    CASE
        WHEN prev_volume IS NULL OR prev_volume = 0
            THEN NULL
        ELSE ROUND((volume_numeric - prev_volume) * 100.0 / prev_volume, 4)
    END                            AS pct_change
FROM filtered
ORDER BY
    ticker,
    market_date;