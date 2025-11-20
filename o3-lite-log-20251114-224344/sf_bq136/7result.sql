WITH
/* 1.  Count all on-chain outgoing transactions (regular + transitions) per address */
OUTGOING_TX AS (
    SELECT "sender"      AS addr
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE  "success" = TRUE
    
    UNION ALL
    
    SELECT "addr"        AS addr
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE  "accepted" = TRUE
),
OUTGOING_COUNTS AS (
    SELECT addr,
           COUNT(*)           AS total_outgoing
    FROM   OUTGOING_TX
    GROUP  BY addr
),

/* 2.  First hop:  source  ->  intermediate */
FIRST_HOP AS (
    SELECT
        "to_addr"            AS intermediate,
        "id"                 AS tx1_id,
        "block_timestamp"    AS ts1
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE  "success" = TRUE
      AND  "sender" = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
    
    UNION ALL
    
    SELECT
        "recipient"          AS intermediate,
        "transaction_id"     AS tx1_id,
        "block_timestamp"    AS ts1
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE  "accepted" = TRUE
      AND  "addr" = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),

/* 3.  Second hop:  intermediate  ->  destination */
SECOND_HOP AS (
    SELECT
        "sender"             AS intermediate,
        "id"                 AS tx2_id,
        "block_timestamp"    AS ts2
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
    WHERE  "success" = TRUE
      AND  "to_addr" = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
    
    UNION ALL
    
    SELECT
        "addr"               AS intermediate,
        "transaction_id"     AS tx2_id,
        "block_timestamp"    AS ts2
    FROM   CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
    WHERE  "accepted" = TRUE
      AND  "recipient" = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
),

/* 4.  Assemble 2-hop paths, enforce chronological order and outgoing ≤ 50 */
PATHS AS (
    SELECT
        fh.tx1_id,
        fh.ts1,
        fh.intermediate,
        sh.tx2_id,
        sh.ts2
    FROM   FIRST_HOP  fh
    JOIN   SECOND_HOP sh
           ON fh.intermediate = sh.intermediate
          AND fh.ts1 < sh.ts2               -- chronological order
    JOIN   OUTGOING_COUNTS oc
           ON oc.addr = fh.intermediate
          AND oc.total_outgoing <= 50       -- filter out high-activity wallets
    WHERE  fh.intermediate NOT IN ('zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz',
                                   'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e')
)

/* 5.  Present the paths in required text format */
SELECT
      'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
  || ' --(tx ' || SUBSTR(tx1_id,1,5) || ')--> '
  || intermediate
  || ' --(tx ' || SUBSTR(tx2_id,1,5) || ')--> '
  || 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'   AS path
FROM  PATHS
ORDER BY ts1, ts2;