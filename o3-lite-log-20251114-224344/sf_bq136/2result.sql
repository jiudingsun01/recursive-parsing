WITH edges AS (   -- all confirmed/accepted outgoing transfers on-chain
    SELECT 
        "sender"      AS from_addr,
        "to_addr"     AS to_addr,
        "id"          AS tx_id,
        "block_timestamp" AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE

    UNION ALL

    SELECT 
        "addr"            AS from_addr,
        "recipient"       AS to_addr,
        "transaction_id"  AS tx_id,
        "block_timestamp" AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
),
/* how many outgoing tx each address has */
outgoing_counts AS (
    SELECT from_addr AS intermediate_addr,
           COUNT(*)  AS outgoing_tx_cnt
    FROM edges
    GROUP BY from_addr
),
/* first hop: from given source to some intermediate */
first_hop AS (
    SELECT
        from_addr        AS source_addr,
        to_addr          AS intermediate_addr,
        tx_id            AS tx1_id,
        block_ts         AS tx1_ts
    FROM edges
    WHERE from_addr = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),
/* second hop: from the same intermediate to the given destination */
second_hop AS (
    SELECT
        from_addr        AS intermediate_addr,
        to_addr          AS dest_addr,
        tx_id            AS tx2_id,
        block_ts         AS tx2_ts
    FROM edges
    WHERE to_addr = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)
SELECT DISTINCT
    CONCAT(
        'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz',
        ' --(tx ',
        LEFT(f.tx1_id, 5),
        ')--> ',
        f.intermediate_addr,
        ' --(tx ',
        LEFT(s.tx2_id, 5),
        ')--> ',
        'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
    ) AS "path"
FROM first_hop      f
JOIN second_hop     s   ON f.intermediate_addr = s.intermediate_addr
JOIN outgoing_counts oc  ON oc.intermediate_addr = f.intermediate_addr
WHERE oc.outgoing_tx_cnt <= 50          -- filter out high-activity wallets
  AND f.tx1_ts < s.tx2_ts               -- ensure chronological order
ORDER BY "path";