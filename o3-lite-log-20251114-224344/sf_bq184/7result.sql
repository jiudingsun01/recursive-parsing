WITH date_series AS (            -- generate every day in the range
    SELECT
        DATEADD(day, SEQ4(), DATE '2017-01-01') AS "DATE"
    FROM TABLE(GENERATOR(ROWCOUNT => 2000))     -- 2000 > 5 years of days
    WHERE DATEADD(day, SEQ4(), DATE '2017-01-01') <= DATE '2021-12-31'
),

raw_creations AS (                -- all CREATE traces, categorised by creator type
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))                     AS "EVENT_DATE",
        CASE WHEN "trace_address" IS NULL THEN 'external' ELSE 'contract' END  AS "CREATOR_TYPE",
        COUNT(*)                                                              AS "CREATIONS"
    FROM (
        SELECT "block_timestamp", "trace_address", "trace_type"
        FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
        UNION ALL
        SELECT "block_timestamp", "trace_address", "trace_type"
        FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    )
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))
          BETWEEN DATE '2017-01-01' AND DATE '2021-12-31'
    GROUP BY "EVENT_DATE", "CREATOR_TYPE"
),

daily_counts AS (                  -- ensure every date has a row
    SELECT
        ds."DATE",
        COALESCE(SUM(CASE WHEN rc."CREATOR_TYPE" = 'external' THEN rc."CREATIONS" END), 0) AS "EXTERNAL_COUNT",
        COALESCE(SUM(CASE WHEN rc."CREATOR_TYPE" = 'contract' THEN rc."CREATIONS" END), 0) AS "CONTRACT_COUNT"
    FROM date_series ds
    LEFT JOIN raw_creations rc
           ON ds."DATE" = rc."EVENT_DATE"
    GROUP BY ds."DATE"
),

cumulative_totals AS (             -- running totals over time
    SELECT
        "DATE",
        SUM("EXTERNAL_COUNT") OVER (ORDER BY "DATE"
                                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "CUMULATIVE_EXTERNAL",
        SUM("CONTRACT_COUNT") OVER (ORDER BY "DATE"
                                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "CUMULATIVE_CONTRACT"
    FROM daily_counts
)

SELECT
    "DATE",
    "CUMULATIVE_EXTERNAL",
    "CUMULATIVE_CONTRACT"
FROM cumulative_totals
ORDER BY "DATE";