WITH merged_io AS (   -- 1. merge INPUTS & OUTPUTS tables
    SELECT "block_timestamp",
           "value",
           'output' AS "record_type"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    
    UNION ALL
    
    SELECT "block_timestamp",
           "value",
           'input'  AS "record_type"
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS          -- assumes the INPUTS table exists
),

output_records AS (   -- 2. keep only the OUTPUT rows
    SELECT "block_timestamp",
           "value"
    FROM merged_io
    WHERE "record_type" = 'output'
),

avg_by_year_merged AS (  -- 3. yearly average from the merged-table method
    SELECT DATE_TRUNC('YEAR', TO_TIMESTAMP("block_timestamp" / 1e6)) AS "year",
           AVG("value") AS "merged_avg"
    FROM output_records
    GROUP BY 1
),

avg_by_year_tx AS (      -- 4. yearly average from the TRANSACTIONS table
    SELECT DATE_TRUNC('YEAR', TO_TIMESTAMP("block_timestamp" / 1e6)) AS "year",
           AVG("output_value") AS "tx_avg"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY 1
),

both AS (                -- 5. keep only years present in both methods
    SELECT m."year",
           m."merged_avg",
           t."tx_avg",
           m."merged_avg" - t."tx_avg" AS "diff"
    FROM avg_by_year_merged m
    INNER JOIN avg_by_year_tx t
            ON m."year" = t."year"
)

-- 6. final result
SELECT "year",
       ROUND("merged_avg", 4) AS "merged_output_avg",
       ROUND("tx_avg", 4)     AS "transaction_output_avg",
       ROUND("diff", 4)       AS "difference"
FROM both
ORDER BY "year";