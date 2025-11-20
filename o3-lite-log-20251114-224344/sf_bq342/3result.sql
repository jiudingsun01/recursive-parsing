WITH

-- 1. Build a complete list of every hour between 2019-01-01 and 2020-12-31 (inclusive)
hours AS (
    SELECT
        DATEADD(
            hour,
            ROW_NUMBER() OVER (ORDER BY seq4()) - 1,
            TO_TIMESTAMP('2019-01-01 00:00:00')
        ) AS "hour_ts"
    FROM TABLE(GENERATOR(ROWCOUNT => 17544))   -- 24 hours × (365 + 366) days = 17 544 hours
),

-- 2. All transfers of the requested token and address conditions in 2019-2020
filtered_transfers AS (
    SELECT
        DATE_TRUNC('hour', TO_TIMESTAMP("block_timestamp" / 1000000))         AS "hour_ts",
        TRY_TO_DECIMAL("value")                                               AS "val_num"
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE  LOWER("token_address") = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
       AND (  LOWER("from_address") = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
           OR LOWER("to_address")   = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f' )
       AND TO_TIMESTAMP("block_timestamp" / 1000000) >= '2019-01-01'
       AND TO_TIMESTAMP("block_timestamp" / 1000000) <  '2021-01-01'
),

-- 3. Sum the token value per hour
hourly_totals AS (
    SELECT
        "hour_ts",
        SUM("val_num") AS "hourly_value"
    FROM filtered_transfers
    GROUP BY "hour_ts"
),

-- 4. Ensure every hour is present; fill missing hours with zero value
hours_complete AS (
    SELECT
        h."hour_ts",
        COALESCE(t."hourly_value", 0) AS "hourly_value"
    FROM hours h
    LEFT JOIN hourly_totals t
           ON h."hour_ts" = t."hour_ts"
),

-- 5. Calculate absolute change versus the previous hour (within the full sequence)
hourly_changes AS (
    SELECT
        "hour_ts",
        EXTRACT(year FROM "hour_ts")                               AS "yr",
        ABS("hourly_value" - LAG("hourly_value") OVER (ORDER BY "hour_ts")) AS "hourly_change"
    FROM hours_complete
)

-- 6. Average hourly changes per year and compute the difference (2020 − 2019)
SELECT
    ROUND(AVG(CASE WHEN "yr" = 2019 THEN "hourly_change" END), 4) AS "avg_hourly_change_2019",
    ROUND(AVG(CASE WHEN "yr" = 2020 THEN "hourly_change" END), 4) AS "avg_hourly_change_2020",
    ROUND(
        AVG(CASE WHEN "yr" = 2020 THEN "hourly_change" END)
      - AVG(CASE WHEN "yr" = 2019 THEN "hourly_change" END), 4
    )                                                             AS "difference_2020_minus_2019"
FROM hourly_changes
WHERE "hourly_change" IS NOT NULL;