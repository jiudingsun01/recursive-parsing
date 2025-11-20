SELECT
    TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp", 6))                AS "date",
    SUM("amount")                                                  AS "total_transaction_amount"
FROM
    CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
WHERE
    TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp", 6)) < '2022-01-01'   -- only dates before 2022
GROUP BY
    TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp", 6))
ORDER BY
    "total_transaction_amount" DESC
LIMIT 1;