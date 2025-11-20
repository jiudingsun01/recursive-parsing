WITH
-- 1. Gather all confirmed outward transfers (regular txs + contract transitions)
"EDGES" AS (
    /* Regular transactions */
    SELECT 
        "sender"              AS "from_addr",
        "to_addr"             AS "to_addr",
        "id"                  AS "tx_id",
        "block_timestamp"     AS "ts"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE

    UNION ALL
    
    /* Contract transitions */
    SELECT
        "addr"                AS "from_addr",
        "recipient"           AS "to_addr",
        "transaction_id"      AS "tx_id",
        "block_timestamp"     AS "ts"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
),

-- 2. Keep only addresses with ≤ 50 outgoing confirmed transfers
"OK_INTERMEDIATES" AS (
    SELECT "from_addr"
    FROM "EDGES"
    GROUP BY "from_addr"
    HAVING COUNT(*) <= 50
),

-- 3. First hop: from the given source address
"FIRST_HOP" AS (
    SELECT *
    FROM "EDGES"
    WHERE "from_addr" = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),

-- 4. Second hop: into the given destination address
"SECOND_HOP" AS (
    SELECT *
    FROM "EDGES"
    WHERE "to_addr" = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)

-- 5. Combine hops ensuring chronology and intermediate-address filter
SELECT
      'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
   || ' --(tx ' || SUBSTR("f"."tx_id", 1, 5) || ')--> '
   || "f"."to_addr"
   || ' --(tx ' || SUBSTR("s"."tx_id", 1, 5) || ')--> '
   || 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'      AS "path"
FROM "FIRST_HOP"  AS "f"
JOIN "SECOND_HOP" AS "s"
     ON  "f"."to_addr" = "s"."from_addr"               -- same intermediate
JOIN "OK_INTERMEDIATES" AS "ok"
     ON  "ok"."from_addr" = "f"."to_addr"              -- ≤ 50 outgoing txs
WHERE "f"."ts" < "s"."ts"                              -- chronological order
;