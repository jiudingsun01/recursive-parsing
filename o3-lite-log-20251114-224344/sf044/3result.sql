WITH magnificent7 AS (
    -- Post-market close prices for Magnificent 7 tickers between Jan 1 and Jun 30 2024
    SELECT
        "TICKER",
        "DATE",
        "VALUE"
    FROM
        FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE
        "VARIABLE" = 'post-market_close'
        AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','NVDA','TSLA')
        AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
), 
start_prices AS (
    -- earliest available post-market close on/after 1-Jan-2024
    SELECT
        "TICKER",
        "VALUE"  AS "START_PRICE"
    FROM (
        SELECT
            "TICKER",
            "VALUE",
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" ASC) AS rn
        FROM magnificent7
    )
    WHERE rn = 1
), 
end_prices AS (
    -- latest available post-market close on/before 30-Jun-2024
    SELECT
        "TICKER",
        "VALUE" AS "END_PRICE"
    FROM (
        SELECT
            "TICKER",
            "VALUE",
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" DESC) AS rn
        FROM magnificent7
    )
    WHERE rn = 1
)
SELECT
    sp."TICKER",
    sp."START_PRICE",
    ep."END_PRICE",
    ROUND( (ep."END_PRICE" - sp."START_PRICE") / sp."START_PRICE" * 100, 4 ) AS "PERCENT_CHANGE_2024YTD"
FROM
    start_prices sp
    JOIN end_prices ep USING ("TICKER")
ORDER BY
    "TICKER";