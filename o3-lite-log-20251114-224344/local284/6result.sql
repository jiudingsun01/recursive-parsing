WITH
-- 1. calculate the overall average loss rate
avg_tbl AS (
    SELECT AVG("loss_rate_%") AS avg_loss_rate
    FROM "veg_loss_rate_df"
),
-- 2. calculate the standard deviation of the loss rates
std_tbl AS (
    SELECT 
        SQRT(
            AVG(
                ("loss_rate_%" - (SELECT avg_loss_rate FROM avg_tbl)) * 
                ("loss_rate_%" - (SELECT avg_loss_rate FROM avg_tbl))
            )
        ) AS std_dev_loss_rate
    FROM "veg_loss_rate_df"
),
-- 3. bring average and std-dev together
stats AS (
    SELECT 
        (SELECT avg_loss_rate FROM avg_tbl) AS avg_loss_rate,
        (SELECT std_dev_loss_rate FROM std_tbl) AS std_dev_loss_rate
)
-- 4. final report: average, std-dev, and counts of items relative to ±1 σ
SELECT
    ROUND(s.avg_loss_rate, 4)              AS average_loss_rate,
    ROUND(s.std_dev_loss_rate, 4)          AS std_dev_loss_rate,
    SUM(CASE WHEN v."loss_rate_%" <  s.avg_loss_rate - s.std_dev_loss_rate THEN 1 ELSE 0 END) AS count_below_one_stddev,
    SUM(CASE WHEN v."loss_rate_%" BETWEEN s.avg_loss_rate - s.std_dev_loss_rate 
                                      AND  s.avg_loss_rate + s.std_dev_loss_rate THEN 1 ELSE 0 END) AS count_within_one_stddev,
    SUM(CASE WHEN v."loss_rate_%" >  s.avg_loss_rate + s.std_dev_loss_rate THEN 1 ELSE 0 END) AS count_above_one_stddev
FROM "veg_loss_rate_df" AS v
CROSS JOIN stats AS s;