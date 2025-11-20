/*--------------------------------------------------------------------
  Average hourly change in transfer value for token
  0x68e54af74b22acaccffa04ccaad13be16ed14eac, limited to:
      • sender  = 0x8babf0ba311aab914c00e8fda7e8558a8b66de5d   OR
      • receiver = 0xfbd6c6b112214d949dcdfb1217153bc0a742862f
  Compare averages for 2019 vs 2020 and return their difference.
--------------------------------------------------------------------*/
WITH sender_side AS (
    /* read only the micro-partitions where the FROM address matches */
    SELECT
        FLOOR("block_timestamp" / 1000000 / 3600) * 3600       AS hour_epoch ,
        SUM(TRY_TO_NUMBER("value"))                           AS hourly_value
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE "token_address" = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND "from_address"  = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
      AND "block_timestamp" BETWEEN 1546300800000000         -- 2019-01-01
                               AND 1609459199000000          -- 2020-12-31 23:59:59
    GROUP BY hour_epoch
), 
receiver_side AS (
    /* read only the micro-partitions where the TO address matches */
    SELECT
        FLOOR("block_timestamp" / 1000000 / 3600) * 3600       AS hour_epoch ,
        SUM(TRY_TO_NUMBER("value"))                           AS hourly_value
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE "token_address" = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND "to_address"    = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
      AND "block_timestamp" BETWEEN 1546300800000000
                               AND 1609459199000000
    GROUP BY hour_epoch
), 
hourly_totals AS (
    /* combine both sides and SUM again to get final hourly totals */
    SELECT
        hour_epoch,
        SUM(hourly_value) AS hourly_value
    FROM (
        SELECT * FROM sender_side
        UNION ALL
        SELECT * FROM receiver_side
    )
    GROUP BY hour_epoch
), 
hourly_changes AS (
    /* compute absolute change vs previous hour */
    SELECT
        hour_epoch,
        YEAR(TO_TIMESTAMP_NTZ(hour_epoch))                                    AS yr,
        ABS(hourly_value - LAG(hourly_value) OVER (ORDER BY hour_epoch))      AS change_val
    FROM hourly_totals
), 
avg_change_per_year AS (
    SELECT
        yr,
        AVG(change_val) AS avg_hourly_change
    FROM hourly_changes
    WHERE change_val IS NOT NULL
      AND yr IN (2019, 2020)
    GROUP BY yr
)
SELECT
      COALESCE((SELECT avg_hourly_change FROM avg_change_per_year WHERE yr = 2020),0)
    - COALESCE((SELECT avg_hourly_change FROM avg_change_per_year WHERE yr = 2019),0)
      AS difference_avg_hourly_change;