WITH
/*--------------------------------------------------------------------
Set the day we are interested in – 14 Oct 2016 (timestamps are stored
in micro-seconds from Unix epoch in the ETC tables)
--------------------------------------------------------------------*/
day_limits AS (
    SELECT 
        1476403200000000::NUMBER AS start_ts,   -- 2016-10-14 00:00:00 UTC
        1476489600000000::NUMBER AS end_ts      -- 2016-10-15 00:00:00 UTC
),
/*--------------------------------------------------------------------
1) External (top-level) successful transactions of 14 Oct 2016
--------------------------------------------------------------------*/
txs AS (
    SELECT  
        LOWER("from_address")  AS sender ,
        LOWER("to_address")    AS receiver ,
        "value"                AS tx_value ,
        "gas"                  AS gas_limit ,
        "gas_price"            AS gas_price ,
        "block_timestamp"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRANSACTIONS", day_limits dl
    WHERE "receipt_status" = 1
      AND "block_timestamp" >= dl.start_ts
      AND "block_timestamp" <  dl.end_ts
),
/*--------------------------------------------------------------------
2) Get (one) miner/coinbase address for every block of the day
   (from reward traces, which carry the miner address)
--------------------------------------------------------------------*/
miners_per_block AS (
    SELECT
        tr."block_timestamp",
        ANY_VALUE(LOWER(tr."to_address")) AS miner_address        -- coinbase
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRACES" tr, day_limits dl
    WHERE tr."trace_type" = 'reward'
      AND tr."block_timestamp" >= dl.start_ts
      AND tr."block_timestamp" <  dl.end_ts
    GROUP BY tr."block_timestamp"
),
/*--------------------------------------------------------------------
3) Build balance-change legs
   a)  Sender  : −value  −fee
   b)  Receiver: +value
   c)  Miner   : +fee
   (fee = gas_limit * gas_price, per specification)
--------------------------------------------------------------------*/
sender_legs AS (
    SELECT
        sender  AS address,
        SUM( - tx_value            -- value sent
             - gas_limit * gas_price ) AS amt
    FROM txs
    WHERE sender IS NOT NULL
    GROUP BY sender
),
receiver_legs AS (
    SELECT
        receiver AS address,
        SUM( tx_value ) AS amt     -- value received
    FROM txs
    WHERE receiver IS NOT NULL
    GROUP BY receiver
),
miner_legs AS (
    SELECT
        mpb.miner_address AS address,
        SUM( txs.gas_limit * txs.gas_price ) AS amt   -- fees earned
    FROM txs
    JOIN miners_per_block mpb
      ON mpb."block_timestamp" = txs."block_timestamp"
    GROUP BY mpb.miner_address
),
/*--------------------------------------------------------------------
4) Aggregate all legs to get net balance change per address
--------------------------------------------------------------------*/
all_legs AS (
    SELECT * FROM sender_legs
    UNION ALL
    SELECT * FROM receiver_legs
    UNION ALL
    SELECT * FROM miner_legs
),
balances AS (
    SELECT
        address,
        SUM(amt) AS net_change
    FROM all_legs
    WHERE address IS NOT NULL
    GROUP BY address
)
/*--------------------------------------------------------------------
5) Return the maximum positive and minimum (most negative) net changes
--------------------------------------------------------------------*/
SELECT 
    ROUND(MAX(net_change), 4) AS "MAX_NET_BALANCE_CHANGE",
    ROUND(MIN(net_change), 4) AS "MIN_NET_BALANCE_CHANGE"
FROM balances;