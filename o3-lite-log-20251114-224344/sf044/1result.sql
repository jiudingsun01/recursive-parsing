WITH magnificent7 AS (
    /*  Tickers for the “Magnificent 7” tech companies  */
    SELECT COLUMN1 AS "TICKER" FROM VALUES
        ('AAPL'),   -- Apple
        ('MSFT'),   -- Microsoft
        ('AMZN'),   -- Amazon
        ('GOOG'),   -- Alphabet (Class C)
        ('GOOGL'),  -- Alphabet (Class A)  (keep both in case one class isn’t present)
        ('META'),   -- Meta Platforms
        ('NVDA'),   -- NVIDIA
        ('TSLA')    -- Tesla
),
prices AS (
    /*  Post-market close prices between Jan 1 and Jun 30 2024  */
    SELECT
        sp."TICKER",
        sp."DATE",
        sp."VALUE"
    FROM
        FINANCE__ECONOMICS.CYBERSYN.STOCK_PRICE_TIMESERIES sp
        JOIN magnificent7 m USING ("TICKER")
    WHERE
        sp."VARIABLE" = 'post-market_close'
        AND sp."DATE" BETWEEN '2024-01-01' AND '2024-06-30'
),
start_prices AS (
    /*  First available trading day on or after Jan 1 2024  */
    SELECT
        "TICKER",
        "DATE"   AS "START_DATE",
        "VALUE"  AS "START_PRICE"
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE") AS rn
        FROM prices
    )
    WHERE rn = 1
),
end_prices AS (
    /*  Last available trading day on or before Jun 30 2024  */
    SELECT
        "TICKER",
        "DATE"   AS "END_DATE",
        "VALUE"  AS "END_PRICE"
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY "TICKER" ORDER BY "DATE" DESC) AS rn
        FROM prices
    )
    WHERE rn = 1
)
SELECT
    s."TICKER",
    s."START_DATE",
    s."START_PRICE",
    e."END_DATE",
    e."END_PRICE",
    ROUND( (e."END_PRICE" - s."START_PRICE") / s."START_PRICE" * 100, 4 ) AS "PERCENT_CHANGE_2024H1"
FROM
    start_prices s
    JOIN end_prices e USING ("TICKER")
ORDER BY
    s."TICKER";