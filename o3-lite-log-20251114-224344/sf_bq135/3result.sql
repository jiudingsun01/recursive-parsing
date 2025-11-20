WITH all_tx AS (
    -- Transactions table
    SELECT
        TO_DATE(TO_TIMESTAMP_LTZ("block_timestamp" / 1000000))      AS "tx_date",
        CAST("amount" AS NUMBER(38, 9))                             AS "amount"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    
    UNION ALL
    
    -- Transitions table
    SELECT
        TO_DATE(TO_TIMESTAMP_LTZ("block_timestamp" / 1000000))      AS "tx_date",
        CAST("amount" AS NUMBER(38, 9))                             AS "amount"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
)

SELECT
    "tx_date"                          AS "date_with_max_total",
    SUM("amount")                      AS "total_transaction_amount"
FROM all_tx
WHERE "tx_date" < '2022-01-01'         -- consider only dates before 2022
GROUP BY "tx_date"
ORDER BY "total_transaction_amount" DESC
FETCH 1 ROWS ONLY;