WITH stats AS (
    SELECT
        AVG("loss_rate_%") AS avg_loss_rate,
        -- population standard deviation
        sqrt(AVG("loss_rate_%" * "loss_rate_%") - AVG("loss_rate_%") * AVG("loss_rate_%")) AS stddev_loss_rate
    FROM "veg_loss_rate_df"
)

SELECT
    ROUND(s.avg_loss_rate, 4)            AS avg_loss_rate,
    SUM(CASE WHEN v."loss_rate_%" <  s.avg_loss_rate - s.stddev_loss_rate THEN 1 END) AS below_one_std_count,
    SUM(CASE WHEN v."loss_rate_%" >  s.avg_loss_rate + s.stddev_loss_rate THEN 1 END) AS above_one_std_count,
    SUM(CASE 
            WHEN v."loss_rate_%" >= s.avg_loss_rate - s.stddev_loss_rate 
             AND v."loss_rate_%" <= s.avg_loss_rate + s.stddev_loss_rate 
         THEN 1 
    END)                                 AS within_one_std_count
FROM "veg_loss_rate_df" AS v
CROSS JOIN stats AS s;