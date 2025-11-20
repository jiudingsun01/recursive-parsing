WITH filtered AS (
    SELECT
        "TICKER",
        "DATE",
        "VALUE"
    FROM FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES
    WHERE "VARIABLE" = 'post-market_close'
      AND "TICKER" IN ('AAPL','MSFT','AMZN','GOOGL','META','NVDA','TSLA')
      AND "DATE" BETWEEN '2024-01-01' AND '2024-06-30'
), first_last_dates AS (
    SELECT
        "TICKER",
        MIN("DATE") AS first_date,
        MAX("DATE") AS last_date
    FROM filtered
    GROUP BY "TICKER"
), first_last_values AS (
    SELECT
        f."TICKER",
        MAX(CASE WHEN f."DATE" = d.first_date THEN f."VALUE" END) AS start_value,
        MAX(CASE WHEN f."DATE" = d.last_date  THEN f."VALUE" END) AS end_value
    FROM filtered f
    JOIN first_last_dates d
      ON f."TICKER" = d."TICKER"
     AND f."DATE" IN (d.first_date, d.last_date)
    GROUP BY f."TICKER"
)
SELECT
    "TICKER",
    ROUND(((end_value - start_value) / start_value) * 100, 4) AS "PERCENT_CHANGE_JAN1_TO_JUN30_2024"
FROM first_last_values
ORDER BY "TICKER";