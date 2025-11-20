WITH all_txs AS (          -- regular transactions + confirmed contract transitions
    SELECT
        "sender"           AS from_addr,
        "to_addr"          AS to_addr,
        "id"               AS tx_id,
        "block_timestamp"  AS ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE

    UNION ALL

    SELECT
        "addr"             AS from_addr,
        "recipient"        AS to_addr,
        "transaction_id"   AS tx_id,
        "block_timestamp"  AS ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
),

addr_outgoing_counts AS (      -- how busy each address is
    SELECT
        from_addr,
        COUNT(*) AS tx_outgoing_cnt
    FROM all_txs
    GROUP BY from_addr
),

allowed_intermediates AS (     -- keep addresses with ≤ 50 outgoing txs
    SELECT from_addr
    FROM addr_outgoing_counts
    WHERE tx_outgoing_cnt <= 50
),

first_hop AS (                 -- source  -> intermediate
    SELECT
        to_addr      AS intermediate_addr,
        tx_id        AS tx1,
        ts           AS ts1
    FROM all_txs
    WHERE from_addr = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),

second_hop AS (                -- intermediate -> destination
    SELECT
        from_addr    AS intermediate_addr,
        tx_id        AS tx2,
        ts           AS ts2
    FROM all_txs
    WHERE to_addr = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)

SELECT DISTINCT
    CONCAT(
        'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz',
        ' --(tx ',
        SUBSTR(f.tx1, 1, 5),
        '..)--> ',
        f.intermediate_addr,
        ' --(tx ',
        SUBSTR(s.tx2, 1, 5),
        '..)--> ',
        'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
    ) AS path
FROM first_hop f
JOIN second_hop s
      ON f.intermediate_addr = s.intermediate_addr
JOIN allowed_intermediates ai
      ON f.intermediate_addr = ai.from_addr       -- enforce ≤ 50 outgoing txs
WHERE s.ts2 > f.ts1                               -- chronological order
ORDER BY 1;