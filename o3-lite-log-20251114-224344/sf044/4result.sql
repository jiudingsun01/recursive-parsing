WITH m7_prices AS (
    SELECT
        "TICKER",
        "DATE",
        "VALUE"
    FROM
        FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE
        "VARIABLE" = 'post-market_close'
        AND "TICKER" IN ('AAPL', 'MSFT', 'AMZN', 'GOOGL', 'NVDA', 'META', 'TSLA')
        AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
),
boundary_dates AS (
    SELECT
        "TICKER",
        MIN("DATE") AS start_date,
        MAX("DATE") AS end_date
    FROM
        m7_prices
    GROUP BY
        "TICKER"
),
boundary_prices AS (
    SELECT
        bd."TICKER",
        bd.start_date,
        bd.end_date,
        sp_start."VALUE" AS start_price,
        sp_end."VALUE"  AS end_price
    FROM
        boundary_dates bd
        JOIN m7_prices sp_start
            ON  sp_start."TICKER" = bd."TICKER"
            AND sp_start."DATE"   = bd.start_date
        JOIN m7_prices sp_end
            ON  sp_end."TICKER" = bd."TICKER"
            AND sp_end."DATE"   = bd.end_date
)
SELECT
    "TICKER",
    start_date,
    end_date,
    start_price,
    end_price,
    (end_price - start_price) / start_price * 100 AS percent_change
FROM
    boundary_prices
ORDER BY
    "TICKER";