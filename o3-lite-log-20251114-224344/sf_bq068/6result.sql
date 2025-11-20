/*---------------------------------------------------------------
  Maximum & minimum final balances per address type for all
  Bitcoin-Cash (BCH) transactions between 2014-03-01 and 2014-04-01
  using double-entry bookkeeping:
     •  inputs  = debits  (negative)
     •  outputs = credits (positive)
----------------------------------------------------------------*/
WITH
    -- 1. Boundary timestamps in micro-seconds for the period
    bounds AS (
        SELECT 
               1393632000000000::NUMBER AS ts_from  -- 2014-03-01 00:00:00 UTC
             , 1396310400000000::NUMBER AS ts_to    -- 2014-04-01 00:00:00 UTC (exclusive)
    ),

    -- 2. Build double–entry rows (inputs negative, outputs positive)
    io_union AS (
        /* Inputs  ➜  negative amounts */
        SELECT
            I."type"                             AS addr_type ,
            -1 * I."value"                       AS amt
        FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS"  I
        JOIN bounds B
          ON I."block_timestamp" BETWEEN B.ts_from AND B.ts_to - 1

        UNION ALL

        /* Outputs ➜ positive amounts */
        SELECT
            O."type"                             AS addr_type ,
            O."value"                            AS amt
        FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS" O
        JOIN bounds B
          ON O."block_timestamp" BETWEEN B.ts_from AND B.ts_to - 1
    ),

    -- 3. Aggregate to get the final balance for every address type
    balances AS (
        SELECT
            addr_type,
            SUM(amt) AS final_balance
        FROM io_union
        GROUP BY addr_type
    ),

    -- 4. Rank balances to find overall max and min
    ranked AS (
        SELECT
            addr_type,
            final_balance,
            RANK() OVER (ORDER BY final_balance DESC) AS r_max,
            RANK() OVER (ORDER BY final_balance ASC)  AS r_min
        FROM balances
    )

-- 5. Return the rows holding the maximum and minimum balances
SELECT
       CASE WHEN r_max = 1 THEN 'MAX' ELSE 'MIN' END AS "METRIC",
       addr_type                                     AS "ADDRESS_TYPE",
       ROUND(final_balance, 4)                       AS "FINAL_BALANCE"
FROM   ranked
WHERE  r_max = 1 OR r_min = 1
ORDER  BY "METRIC";