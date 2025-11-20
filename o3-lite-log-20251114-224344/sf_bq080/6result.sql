/* Daily cumulative count of contracts created by
   1) external users  (trace_address IS NULL OR = '')
   2) other contracts (trace_address NOT NULL AND <> '')
   for 30-Aug-2018 … 30-Sep-2018 (inclusive)                         */

WITH
/* 1. all “create” traces during the requested period,
      classified by creator type                                       */
creates AS (
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))            AS "DT",
        CASE
            WHEN "trace_address" IS NULL OR "trace_address" = '' THEN 'EXTERNAL_USER'
            ELSE 'CONTRACT'
        END                                                           AS "CREATOR_TYPE",
        COUNT(*)                                                      AS "CNT"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY "DT", "CREATOR_TYPE"
),

/* 2. generate every calendar date in the interval (32 days total)      */
date_range AS (
    SELECT DATEADD(day, seq4(), TO_DATE('2018-08-30')) AS "DT"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))
),

/* 3. join daily counts to full date range, filling gaps with zeros     */
daily AS (
    SELECT
        d."DT",
        COALESCE(ext."CNT", 0) AS "NEW_EXTERNAL_USER",
        COALESCE(cnt."CNT", 0) AS "NEW_CONTRACT"
    FROM date_range d
    LEFT JOIN (SELECT * FROM creates WHERE "CREATOR_TYPE" = 'EXTERNAL_USER') ext
           ON d."DT" = ext."DT"
    LEFT JOIN (SELECT * FROM creates WHERE "CREATOR_TYPE" = 'CONTRACT') cnt
           ON d."DT" = cnt."DT"
),

/* 4. cumulative sums to ensure strictly non-decreasing totals          */
cum AS (
    SELECT
        "DT",
        SUM("NEW_EXTERNAL_USER") OVER (ORDER BY "DT"
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
              AS "CUM_EXTERNAL_USER_CONTRACTS",
        SUM("NEW_CONTRACT")      OVER (ORDER BY "DT"
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
              AS "CUM_CONTRACT_CREATED_CONTRACTS"
    FROM daily
)

SELECT
    "DT"                                          AS "DATE",
    "CUM_EXTERNAL_USER_CONTRACTS",
    "CUM_CONTRACT_CREATED_CONTRACTS"
FROM cum
ORDER BY "DT";