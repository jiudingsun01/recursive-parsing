-- Find the calendar date (UTC) before 2022 with the highest total ZIL transferred
WITH tx AS (
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000)) AS "tx_date",          -- convert µ-epoch to DATE
        CAST("amount" AS NUMBER(38, 12))                AS "amount"              -- ensure numeric precision
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
)

SELECT
    "tx_date"                           AS "date_with_highest_total_amount",
    SUM("amount")                       AS "total_amount"
FROM tx
WHERE "tx_date" < '2022-01-01'                                       -- only dates before 2022
GROUP BY "tx_date"
ORDER BY "total_amount" DESC
LIMIT 1;