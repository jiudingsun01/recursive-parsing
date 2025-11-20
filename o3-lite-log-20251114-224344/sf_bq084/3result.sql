WITH ALL_TX AS (
    /* Polygon main-net transactions for 2023 */
    SELECT 
        "block_timestamp"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_POLYGON_MAINNET_US."TRANSACTIONS"
    WHERE EXTRACT(year FROM "block_timestamp") = 2023
    
    UNION ALL
    
    /* Cronos main-net transactions for 2023 */
    SELECT 
        "block_timestamp"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS"
    WHERE EXTRACT(year FROM "block_timestamp") = 2023
),
MONTHLY AS (
    SELECT
        DATE_TRUNC('month', "block_timestamp")       AS "month_start",
        COUNT(*)                                      AS "monthly_tx_count"
    FROM ALL_TX
    GROUP BY DATE_TRUNC('month', "block_timestamp")
)
SELECT
    "monthly_tx_count"                                                            AS "monthly_transaction_count",
    ROUND(
        "monthly_tx_count" / 
        DATEDIFF(
            'second', 
            "month_start", 
            DATEADD(month, 1, "month_start")
        ), 
        4
    )                                                                             AS "transactions_per_second",
    EXTRACT(year  FROM "month_start")                                             AS "year",
    EXTRACT(month FROM "month_start")                                             AS "month"
FROM MONTHLY
ORDER BY "monthly_transaction_count" DESC;