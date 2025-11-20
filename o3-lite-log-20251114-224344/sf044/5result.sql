WITH universe AS (
    SELECT 
        "TICKER",
        "DATE",
        "VALUE"
    FROM FINANCE__ECONOMICS.CYBERSYN."STOCK_PRICE_TIMESERIES"
    WHERE 
        "VARIABLE" = 'post-market_close'
        AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','NVDA','TSLA')
        AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
), 
start_prices AS (
    SELECT 
        "TICKER",
        "VALUE" AS "START_VALUE"
    FROM (
        SELECT 
            "TICKER",
            "VALUE",
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" ASC) AS rn
        FROM universe
    )
    WHERE rn = 1
), 
end_prices AS (
    SELECT 
        "TICKER",
        "VALUE" AS "END_VALUE"
    FROM (
        SELECT 
            "TICKER",
            "VALUE",
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" DESC) AS rn
        FROM universe
    )
    WHERE rn = 1
)
SELECT
    s."TICKER",
    s."START_VALUE",
    e."END_VALUE",
    ROUND((e."END_VALUE" - s."START_VALUE") / s."START_VALUE" * 100, 4) AS "PCT_CHANGE_PERCENT"
FROM start_prices s
JOIN end_prices e USING ("TICKER")
ORDER BY "PCT_CHANGE_PERCENT" DESC;