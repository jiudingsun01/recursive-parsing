WITH edges AS (      -- unify regular transactions and contract transitions
    SELECT
        "sender"          AS from_addr,
        "to_addr"         AS to_addr,
        "id"              AS tx_id,
        "block_timestamp" AS block_timestamp
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE

    UNION ALL

    SELECT
        "addr"            AS from_addr,
        "recipient"       AS to_addr,
        "transaction_id"  AS tx_id,
        "block_timestamp" AS block_timestamp
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
),
out_counts AS (       -- count outgoing txs per address to filter noisy wallets
    SELECT
        from_addr,
        COUNT(*) AS out_cnt
    FROM edges
    GROUP BY from_addr
),
s_edges AS (          -- first hop: from source to some intermediate
    SELECT
        e.to_addr         AS intermediate,
        e.tx_id           AS tx1,
        e.block_timestamp AS ts1
    FROM edges e
    WHERE e.from_addr = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),
i_edges AS (          -- second hop: from the same intermediate to destination
    SELECT
        e.from_addr       AS intermediate,
        e.tx_id           AS tx2,
        e.block_timestamp AS ts2
    FROM edges e
    WHERE e.to_addr = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)
SELECT DISTINCT
      'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
   || ' --(tx ' || SUBSTR(s.tx1, 1, 5) || ')--> '
   || s.intermediate
   || ' --(tx ' || SUBSTR(i.tx2, 1, 5) || ')--> '
   || 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'   AS path
FROM s_edges s
JOIN i_edges i
      ON s.intermediate = i.intermediate            -- same middle address
JOIN out_counts oc
      ON oc.from_addr = s.intermediate              -- check activity of intermediate
WHERE oc.out_cnt <= 50                              -- exclude high-activity wallets
  AND i.ts2 >= s.ts1                                -- chronological order
;