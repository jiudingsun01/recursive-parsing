WITH outgoing AS (   /* all confirmed outward transfers */
    /* regular transactions */
    SELECT 
        "sender"          AS from_addr,
        "to_addr"         AS to_addr,
        "id"              AS tx_id,
        "block_timestamp" AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE "success" = TRUE
          AND "to_addr" IS NOT NULL

    UNION ALL

    /* contract transitions that were accepted (executed) */
    SELECT
        "addr"            AS from_addr,
        "recipient"       AS to_addr,
        "transaction_id"  AS tx_id,
        "block_timestamp" AS block_ts
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE "accepted" = TRUE
          AND "recipient" IS NOT NULL
),

/* count total outgoing txs for every address (used to filter intermediates) */
outgoing_counts AS (
    SELECT from_addr, COUNT(*) AS out_cnt
    FROM outgoing
    GROUP BY from_addr
),

/* first leg: from the given source */
first_hop AS (
    SELECT o.*
    FROM outgoing o
    WHERE o.from_addr = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),

/* second leg: ending at the given destination */
second_hop AS (
    SELECT o.*
    FROM outgoing o
    WHERE o.to_addr = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)

/* assemble 2–hop paths with intermediate filter */
SELECT DISTINCT
    CONCAT(
        'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz',
        ' --(tx ', LEFT(f.tx_id, 5), ')--> ',
        f.to_addr,
        ' --(tx ', LEFT(s.tx_id, 5), ')--> ',
        'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
    ) AS path
FROM first_hop  AS f
JOIN second_hop AS s
     ON f.to_addr = s.from_addr            /* same intermediate */
    AND f.block_ts < s.block_ts            /* chronological order */
JOIN outgoing_counts c
     ON c.from_addr = f.to_addr            /* count for the intermediate */
    AND c.out_cnt <= 50                    /* exclude high-activity wallets */;