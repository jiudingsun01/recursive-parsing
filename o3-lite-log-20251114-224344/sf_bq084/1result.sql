WITH all_transactions AS (

    /* Polygon main-net transactions */
    SELECT
        "block_timestamp"
    FROM
        "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_POLYGON_MAINNET_US"."TRANSACTIONS"

    UNION ALL

    /* Cronos main-net transactions */
    SELECT
        "block_timestamp"
    FROM
        "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_CRONOS_MAINNET_US"."TRANSACTIONS"
),

monthly_agg AS (
    SELECT
        DATE_TRUNC('month', "block_timestamp")        AS month_start,
        COUNT(*)                                      AS monthly_transaction_count
    FROM
        all_transactions
    WHERE
        EXTRACT(year FROM "block_timestamp") = 2023          -- keep only year 2023
    GROUP BY
        DATE_TRUNC('month', "block_timestamp")
)

SELECT
    EXTRACT(year  FROM month_start)                                     AS "year",
    EXTRACT(month FROM month_start)                                     AS "month",
    monthly_transaction_count,
    ROUND(
        monthly_transaction_count
        / DATEDIFF(
              'second',
              month_start,
              DATEADD('month', 1, month_start)      -- exact number of seconds in the month
          ),
        4
    )                                                                   AS transactions_per_second
FROM
    monthly_agg
ORDER BY
    monthly_transaction_count DESC;