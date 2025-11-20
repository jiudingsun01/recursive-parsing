WITH ALL_TRANSACTIONS AS (
    -------------------------------------------------------------------
    -- 1.  Collect every transaction record (no deduping)                   
    -------------------------------------------------------------------
    SELECT "block_timestamp"
    FROM   GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_POLYGON_MAINNET_US."TRANSACTIONS"
    
    UNION ALL
    
    SELECT "block_timestamp"
    FROM   GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS"
),
TX_2023 AS (
    -------------------------------------------------------------------
    -- 2.  Keep only the 2023 records and pre-compute year/month values    
    -------------------------------------------------------------------
    SELECT
        "block_timestamp",
        DATE_TRUNC('month', "block_timestamp")                      AS month_start,
        EXTRACT(year  FROM "block_timestamp")                       AS "YEAR",
        EXTRACT(month FROM "block_timestamp")                       AS "MONTH"
    FROM ALL_TRANSACTIONS
    WHERE EXTRACT(year FROM "block_timestamp") = 2023
)
-----------------------------------------------------------------------
-- 3.  Aggregate per month, count rows and compute TPS exactly         
-----------------------------------------------------------------------
SELECT
    "YEAR",
    "MONTH",
    COUNT(*)                                            AS "MONTHLY_TRANSACTION_COUNT",
    ROUND(
        COUNT(*)::FLOAT /
        DATEDIFF(
            'second',
            MIN(month_start),                       -- first second of the month
            DATEADD('month', 1, MIN(month_start))   -- first second of next month
        ),
        4
    )                                                 AS "TRANSACTIONS_PER_SECOND"
FROM TX_2023
GROUP BY
    "YEAR",
    "MONTH"
ORDER BY
    "MONTHLY_TRANSACTION_COUNT" DESC;