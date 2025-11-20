WITH all_transactions AS (
    /* Polygon transactions in 2023 */
    SELECT
        "block_timestamp"
    FROM "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_POLYGON_MAINNET_US"."TRANSACTIONS"
    WHERE YEAR("block_timestamp") = 2023

    UNION ALL

    /* Cronos transactions in 2023 */
    SELECT
        "block_timestamp"
    FROM "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_CRONOS_MAINNET_US"."TRANSACTIONS"
    WHERE YEAR("block_timestamp") = 2023
),
monthly_agg AS (
    SELECT
        DATE_TRUNC('month', "block_timestamp")      AS month_start,
        COUNT(*)                                    AS monthly_transaction_count
    FROM all_transactions
    GROUP BY month_start
)
SELECT
    monthly_transaction_count                                               AS "monthly_transaction_count",
    ROUND(
        monthly_transaction_count
        / DATEDIFF(
              'second',
              month_start,
              DATEADD('month', 1, month_start)
          ),
        4
    )                                                                       AS "transactions_per_second",
    YEAR(month_start)                                                       AS "year",
    MONTH(month_start)                                                      AS "month"
FROM monthly_agg
ORDER BY monthly_transaction_count DESC;