/* ---------------------------------------------------------------
   Difference between the average hourly change in transfer value
   of token 0x68e54af74b22acaccffa04ccaad13be16ed14eac
   (only transfers where sender = 0x8babf0ba311aab914c00e8fda7e8558a8b66de5d
    OR receiver = 0xfbd6c6b112214d949dcdfb1217153bc0a742862f)
   between calendar years 2019 and 2020.
-----------------------------------------------------------------*/
WITH src AS (   -- 1)  EARLY, highly-selective filter to minimise scanned data
    SELECT
        "block_timestamp",
        "value"
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE "token_address" = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND "block_timestamp" BETWEEN 1546300800000000 /* 2019-01-01 */
                                AND 1609459199000000 /* 2020-12-31 23:59:59 */
      AND (
              "from_address" = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
           OR "to_address"   = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
          )
),
hourly_totals AS (  -- 2) aggregate token value per blockchain hour
    SELECT
        FLOOR("block_timestamp" / 3600000000)                       AS hour_epoch,        -- micro-sec to hour index
        SUM(TRY_TO_DECIMAL("value"))                                AS hour_total
    FROM src
    GROUP BY hour_epoch
),
hourly_changes AS ( -- 3) compute change from previous hour *within the same year*
    SELECT
        hour_epoch,
        hour_total,
        hour_total - LAG(hour_total) 
                     OVER (PARTITION BY YEAR(TO_TIMESTAMP(hour_epoch*3600))
                           ORDER BY hour_epoch)                     AS hour_change
    FROM hourly_totals
),
yearly_avg AS (     -- 4) average hourly change per year
    SELECT
        YEAR(TO_TIMESTAMP(hour_epoch * 3600))                       AS yr,
        AVG(hour_change)                                            AS avg_hour_change
    FROM hourly_changes
    WHERE hour_change IS NOT NULL
    GROUP BY YEAR(TO_TIMESTAMP(hour_epoch * 3600))
)
SELECT
    ROUND(
        COALESCE((SELECT avg_hour_change FROM yearly_avg WHERE yr = 2020), 0)
      - COALESCE((SELECT avg_hour_change FROM yearly_avg WHERE yr = 2019), 0),
        4
    ) AS difference_avg_hourly_change;