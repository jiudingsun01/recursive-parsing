/* 1) Get all transfers of the token
      – token address 0x68e54af74b22acaccffa04ccaad13be16ed14eac
      – either sent by 0x8babf0ba311aab914c00e8fda7e8558a8b66de5d
        OR received by 0xfbd6c6b112214d949dcdfb1217153bc0a742862f
      – between 2019-01-01 00:00:00 and 2020-12-31 23:59:59 (UTC)
*/
WITH transfers AS (
    SELECT
        DATE_TRUNC(
            'HOUR',
            TO_TIMESTAMP("block_timestamp" / 1000000)   -- convert µs to seconds → timestamp
        )                           AS "hour_ts",
        TRY_TO_DECIMAL("value")     AS "val"
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE "token_address" = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND (
            LOWER("from_address") = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
         OR LOWER("to_address")   = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
      )
      AND "block_timestamp" BETWEEN 1546300800000000   -- 2019-01-01 00:00:00 UTC
                               AND 1609459199000000   -- 2020-12-31 23:59:59 UTC
),

/* 2) Aggregate per hour (total amount transferred in that hour) */
hourly AS (
    SELECT
        "hour_ts",
        SUM("val") AS "hour_value"
    FROM transfers
    GROUP BY "hour_ts"
),

/* 3) Hour-over-hour absolute change in value */
diffs AS (
    SELECT
        "hour_ts",
        YEAR("hour_ts")                  AS "yr",
        ABS("hour_value"
            - LAG("hour_value") OVER (ORDER BY "hour_ts")
        )                                AS "change"
    FROM hourly
),

/* 4) Average hourly change per calendar year (ignore first hour of each year where change is NULL) */
year_avg AS (
    SELECT
        "yr",
        AVG("change") AS "avg_change"
    FROM diffs
    WHERE "yr" IN (2019, 2020)
      AND "change" IS NOT NULL
    GROUP BY "yr"
)

/* 5) Return the difference: 2020 average – 2019 average (4-decimal precision) */
SELECT
    ROUND(
        MAX(CASE WHEN "yr" = 2020 THEN "avg_change" END)
      - MAX(CASE WHEN "yr" = 2019 THEN "avg_change" END),
        4
    ) AS "difference_avg_hourly_change"
FROM year_avg;