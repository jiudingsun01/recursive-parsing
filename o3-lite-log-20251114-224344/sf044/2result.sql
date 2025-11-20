WITH base AS (
    SELECT
        "TICKER",
        "DATE",
        "VALUE"                                                        AS price,
        ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE")      AS rn_start,
        ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" DESC) AS rn_end
    FROM FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE "VARIABLE" = 'post-market_close'
      AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','TSLA','NVDA')
      AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
),

start_prices AS (
    SELECT
        "TICKER",
        "DATE"  AS start_date,
        price   AS start_price
    FROM base
    WHERE rn_start = 1
),

end_prices AS (
    SELECT
        "TICKER",
        "DATE"  AS end_date,
        price   AS end_price
    FROM base
    WHERE rn_end = 1
)

SELECT
    s."TICKER",
    s.start_date                              AS "START_DATE",
    s.start_price                             AS "START_POST_MARKET_CLOSE_PRICE",
    e.end_date                                AS "END_DATE",
    e.end_price                               AS "END_POST_MARKET_CLOSE_PRICE",
    ROUND((e.end_price - s.start_price) / s.start_price * 100, 4) 
                                             AS "PERCENT_CHANGE"
FROM start_prices s
JOIN end_prices   e
  ON s."TICKER" = e."TICKER"
ORDER BY s."TICKER";