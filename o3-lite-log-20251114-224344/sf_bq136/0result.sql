WITH edges AS (
    /* all confirmed outgoing relations (regular tx + accepted contract transitions) */
    SELECT 
        "sender"            AS from_addr,
        "to_addr"           AS to_addr,
        "id"                AS tx_id,
        "block_timestamp"   AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE

    UNION ALL

    SELECT
        "addr"              AS from_addr,
        "recipient"         AS to_addr,
        "transaction_id"    AS tx_id,
        "block_timestamp"   AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
),

/* filter out high-activity addresses ( > 50 outgoing txs )                        */
small_out_degree AS (
    SELECT 
        from_addr
    FROM edges
    GROUP BY from_addr
    HAVING COUNT(*) <= 50
),

/* first hop starting from the given source                                       */
first_hop AS (
    SELECT 
        e1.from_addr          AS source_addr,
        e1.to_addr            AS intermediate_addr,
        e1.tx_id              AS tx1,
        e1.block_ts           AS ts1
    FROM edges e1
    WHERE e1.from_addr = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
)

/* ------------------------------------------------------------------------------ */
SELECT
    CONCAT(
        fh.source_addr,
        ' --(tx ', SUBSTR(fh.tx1, 1, 5), ')--> ',
        fh.intermediate_addr,
        ' --(tx ', SUBSTR(e2.tx_id, 1, 5), ')--> ',
        e2.to_addr
    ) AS path
FROM first_hop       fh
JOIN small_out_degree sod         ON sod.from_addr = fh.intermediate_addr      -- keep only low-activity intermediates
JOIN edges            e2          ON e2.from_addr = fh.intermediate_addr
                                   AND e2.to_addr = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
                                   AND e2.block_ts  > fh.ts1                    -- chronological order
ORDER BY fh.ts1, e2.block_ts;