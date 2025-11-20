WITH "TX_UNION" AS (
    /* Inputs side */
    SELECT 
        fl.value::string                            AS "ADDRESS",
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1000000))  AS "TX_DATE",
        "value"                                     AS "TX_VALUE"
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS,
         LATERAL FLATTEN(input => "addresses") fl
    
    UNION ALL
    
    /* Outputs side */
    SELECT 
        fl.value::string                            AS "ADDRESS",
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1000000))  AS "TX_DATE",
        "value"                                     AS "TX_VALUE"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS,
         LATERAL FLATTEN(input => "addresses") fl
),
"OCT_TX" AS (   /* keep only October-2017 activity */
    SELECT *
    FROM "TX_UNION"
    WHERE "TX_DATE" BETWEEN '2017-10-01' AND '2017-10-31'
),
"ADDR_AGG" AS ( /* final date & value totals per address */
    SELECT
        "ADDRESS",
        MAX("TX_DATE")          AS "LAST_TX_DATE",
        SUM("TX_VALUE")         AS "TOTAL_VALUE"
    FROM "OCT_TX"
    GROUP BY "ADDRESS"
),
"MAX_DATE" AS ( /* latest last-transaction date in the month */
    SELECT MAX("LAST_TX_DATE") AS "LATEST_DATE"
    FROM "ADDR_AGG"
),
"FINAL_SET" AS (/* addresses whose last transaction is on that latest date */
    SELECT a.*
    FROM "ADDR_AGG" a
    JOIN "MAX_DATE" m
      ON a."LAST_TX_DATE" = m."LATEST_DATE"
)
SELECT 
    "ADDRESS",
    "LAST_TX_DATE",
    "TOTAL_VALUE"
FROM "FINAL_SET"
ORDER BY 
    "LAST_TX_DATE" DESC,
    "TOTAL_VALUE"  DESC
LIMIT 1;