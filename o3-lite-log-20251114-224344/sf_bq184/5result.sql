WITH calendar AS (                    -- 1. All days from 2017-01-01 to 2021-12-31 (inclusive)
    SELECT
        DATEADD(day, seq4(), '2017-01-01') AS "date"
    FROM TABLE(
        GENERATOR(ROWCOUNT => 1826)       -- 5 years (2017-2021) = 1 826 days
    )
),
traces_union AS (                      -- 2. Union of the two traces tables
    SELECT "block_timestamp", "trace_address", "trace_type"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    UNION ALL
    SELECT "block_timestamp", "trace_address", "trace_type"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
),
events AS (                            -- 3. Contract-creation events with creator classification
    SELECT
        CAST(DATE_TRUNC('day', TO_TIMESTAMP("block_timestamp" / 1000000)) AS DATE) AS event_date,
        CASE
            WHEN "trace_address" IS NULL OR "trace_address" = '' THEN 'external'
            ELSE 'contract'
        END                                                           AS creator_type,
        COUNT(*)                                                      AS daily_count
    FROM traces_union
    WHERE "trace_type" = 'create'
          AND TO_TIMESTAMP("block_timestamp" / 1000000)
              BETWEEN '2017-01-01 00:00:00' AND '2021-12-31 23:59:59'
    GROUP BY event_date, creator_type
),
daily_counts AS (                      -- 4. One row per date with counts split by creator type
    SELECT
        event_date                                            AS "date",
        SUM(CASE WHEN creator_type = 'external' THEN daily_count ELSE 0 END)  AS external_daily,
        SUM(CASE WHEN creator_type = 'contract' THEN daily_count ELSE 0 END)  AS contract_daily
    FROM events
    GROUP BY event_date
),
calendar_counts AS (                   -- 5. Fill missing dates with zeros
    SELECT
        c."date",
        COALESCE(d.external_daily, 0) AS external_daily,
        COALESCE(d.contract_daily, 0) AS contract_daily
    FROM calendar c
    LEFT JOIN daily_counts d
           ON c."date" = d."date"
),
final AS (                             -- 6. Cumulative totals
    SELECT
        "date",
        SUM(external_daily) OVER (ORDER BY "date")  AS cumulative_external,
        SUM(contract_daily)  OVER (ORDER BY "date") AS cumulative_contract
    FROM calendar_counts
)
SELECT
    "date",
    cumulative_external,
    cumulative_contract
FROM final
ORDER BY "date";