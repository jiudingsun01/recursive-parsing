WITH
    -- cut-off timestamp (2021-09-01 00:00:00 UTC) in micro-seconds
    params AS (
        SELECT 1630454400000000::NUMBER AS "cutoff_ts"
    ),

    /* -----------------------------------------------------------
       1. Address with the highest number of successful transactions
          – success = status = 1
          – exclude delegatecall, callcode, staticcall
    ----------------------------------------------------------- */
    eligible_traces AS (
        SELECT DISTINCT
               LOWER("from_address")  AS "from_address",
               "transaction_hash"
        FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t, params p
        WHERE t."status" = 1
          AND t."block_timestamp" < p."cutoff_ts"
          AND (t."call_type" IS NULL
               OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
    ),
    ranked_senders AS (
        SELECT
            "from_address",
            COUNT(*) AS "tx_cnt",
            ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, "from_address") AS rn
        FROM eligible_traces
        GROUP BY "from_address"
    ),
    target AS (                -- the address we need the balance for
        SELECT "from_address" AS "addr"
        FROM ranked_senders
        WHERE rn = 1
    ),

    /* -----------------------------------------------------------
       2. Incoming value (includes miner rewards because they are
          regular traces of type 'reward' whose call_type is NULL)
    ----------------------------------------------------------- */
    incoming AS (
        SELECT SUM(CAST(t."value" AS NUMBER(38,0))) AS "in_wei"
        FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t
        JOIN params p   ON 1 = 1
        JOIN target a   ON LOWER(t."to_address") = a."addr"
        WHERE t."block_timestamp" < p."cutoff_ts"
          AND (t."call_type" IS NULL
               OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
    ),

    /* -----------------------------------------------------------
       3. Outgoing value
    ----------------------------------------------------------- */
    outgoing AS (
        SELECT SUM(CAST(t."value" AS NUMBER(38,0))) AS "out_wei"
        FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t
        JOIN params p   ON 1 = 1
        JOIN target a   ON LOWER(t."from_address") = a."addr"
        WHERE t."block_timestamp" < p."cutoff_ts"
          AND (t."call_type" IS NULL
               OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
    ),

    /* -----------------------------------------------------------
       4. Gas cost for all top-level transactions sent by the address
    ----------------------------------------------------------- */
    gas_cost AS (
        SELECT SUM(tx."gas" * COALESCE(tx."receipt_effective_gas_price",
                                       tx."gas_price")) AS "gas_wei"
        FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
        JOIN params p ON 1 = 1
        JOIN target a ON LOWER(tx."from_address") = a."addr"
        WHERE tx."block_timestamp" < p."cutoff_ts"
          AND tx."receipt_status" = 1            -- successful only
    )

/* -----------------------------------------------------------
   5. Final balance (convert Wei → Ether and keep 4 decimals)
----------------------------------------------------------- */
SELECT
       a."addr"                                                             AS "address",
       ROUND( (COALESCE(i."in_wei",0)
              -COALESCE(o."out_wei",0)
              -COALESCE(g."gas_wei",0)) / 1e18, 4)                          AS "final_balance_eth"
FROM target  a
LEFT JOIN incoming i ON 1=1
LEFT JOIN outgoing o ON 1=1
LEFT JOIN gas_cost g ON 1=1;