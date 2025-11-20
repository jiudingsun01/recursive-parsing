WITH start_prices AS (
    SELECT 
        "TICKER",
        "VALUE"          AS "START_PRICE"
    FROM FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE "VARIABLE" = 'post-market_close'
      AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','NVDA','TSLA')
      AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
    QUALIFY "DATE" = MIN("DATE") OVER (PARTITION BY "TICKER")
), 
end_prices AS (
    SELECT 
        "TICKER",
        "VALUE"          AS "END_PRICE"
    FROM FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE "VARIABLE" = 'post-market_close'
      AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','NVDA','TSLA')
      AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
    QUALIFY "DATE" = MAX("DATE") OVER (PARTITION BY "TICKER")
)
SELECT 
    sp."TICKER",
    ofsi."SECURITY_NAME"                                       AS "COMPANY_NAME",
    ROUND(((ep."END_PRICE" - sp."START_PRICE") / sp."START_PRICE") * 100, 4) 
                                                               AS "PERCENT_CHANGE_JAN1_TO_JUN30_2024"
FROM start_prices sp
JOIN end_prices ep
  ON sp."TICKER" = ep."TICKER"
LEFT JOIN FINANCE__ECONOMICS.CYBERSYN.OPENFIGI_SECURITY_INDEX ofsi
  ON ofsi."PRIMARY_TICKER" = sp."TICKER"
ORDER BY sp."TICKER";