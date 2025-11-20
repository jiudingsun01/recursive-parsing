WITH date_range AS (   -- build every calendar day in the required period
    SELECT 
        TO_DATE('2018-08-30') + SEQ4() AS "date"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))              -- 32 days: 30-Aug-2018 … 30-Sep-2018
), 

daily_creates AS (     -- count contract-creation traces per day and creator type
    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp", 6))               AS "date",
        SUM(CASE WHEN "trace_address" IS NULL THEN 1 ELSE 0 END)      AS external_cnt,   -- created directly by EOA
        SUM(CASE WHEN "trace_address" IS NOT NULL THEN 1 ELSE 0 END)  AS contract_cnt    -- created by another contract
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp", 6))
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY 1
),

daily_with_zeros AS (  -- ensure every calendar day is present
    SELECT
        d."date",
        COALESCE(c.external_cnt, 0) AS external_cnt,
        COALESCE(c.contract_cnt, 0) AS contract_cnt
    FROM date_range d
    LEFT JOIN daily_creates c
           ON d."date" = c."date"
)

-- final result: cumulative (monotonically non-decreasing) totals per day
SELECT
    "date",
    SUM(external_cnt) OVER (ORDER BY "date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)  AS cumulative_external_creates,
    SUM(contract_cnt) OVER (ORDER BY "date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)  AS cumulative_contract_creates
FROM daily_with_zeros
ORDER BY "date";