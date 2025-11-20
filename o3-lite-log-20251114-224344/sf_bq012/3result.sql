WITH
/* -----------------  Ether transfers from traces ----------------- */
trace_in AS (   -- incoming value
    SELECT LOWER("to_address")      AS address ,
           SUM("value")             AS incoming_value
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1                              -- only successful traces
      AND "to_address" IS NOT NULL
      AND "to_address" <> ''
      AND ( "call_type" IS NULL                    -- exclude delegate/callcode/staticcall
            OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY LOWER("to_address")
),
trace_out AS (  -- outgoing value
    SELECT LOWER("from_address")    AS address ,
           SUM("value")             AS outgoing_value
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1
      AND "from_address" IS NOT NULL
      AND "from_address" <> ''
      AND ( "call_type" IS NULL
            OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY LOWER("from_address")
),
/* -----------------  Gas fees (successful txs only) -------------- */
sender_fees AS (      -- fee paid by transaction sender
    SELECT LOWER("from_address")    AS address ,
           SUM("receipt_gas_used" * "gas_price")  AS sender_fee
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS
    WHERE "receipt_status" = 1
      AND "from_address" IS NOT NULL
      AND "from_address" <> ''
    GROUP BY LOWER("from_address")
),
miner_fees AS (       -- fee earned by block miner
    SELECT LOWER(b."miner")         AS address ,
           SUM(t."receipt_gas_used" * t."gas_price") AS miner_fee
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS  t
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.BLOCKS        b
      ON b."hash" = t."block_hash"
    WHERE t."receipt_status" = 1
      AND b."miner" IS NOT NULL
      AND b."miner" <> ''
    GROUP BY LOWER(b."miner")
),
/* -----------------  Combine all balance components -------------- */
all_addresses AS (     -- union of every address appearing in any component
    SELECT address FROM trace_in
    UNION
    SELECT address FROM trace_out
    UNION
    SELECT address FROM sender_fees
    UNION
    SELECT address FROM miner_fees
),
balances AS (
    SELECT
        a.address,
        COALESCE(ti.incoming_value ,0)                 -- incoming from traces
      - COALESCE(toi.outgoing_value ,0)                -- outgoing from traces
      + COALESCE(mf.miner_fee       ,0)                -- miner gas fees earned
      - COALESCE(sf.sender_fee      ,0)                -- gas fees paid by sender
        AS balance
    FROM all_addresses              a
    LEFT JOIN trace_in    ti ON a.address = ti.address
    LEFT JOIN trace_out   toi ON a.address = toi.address
    LEFT JOIN miner_fees  mf ON a.address = mf.address
    LEFT JOIN sender_fees sf ON a.address = sf.address
),
/* -----------------  Top 10 addresses by net balance ------------- */
top10 AS (
    SELECT *
    FROM balances
    ORDER BY balance DESC
    LIMIT 10
)
/* -----------------  Final average (in quadrillions, 10^15) ------ */
SELECT
    ROUND( AVG(balance) / 1e15 , 2)  AS "AVG_BALANCE_QUADRILLIONS"
FROM top10;