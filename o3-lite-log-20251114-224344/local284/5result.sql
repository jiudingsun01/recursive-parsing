WITH agg AS (
    SELECT 
        COUNT(*) AS n,
        AVG("loss_rate_%") AS avg_loss,
        SUM("loss_rate_%") AS sum_loss,
        SUM("loss_rate_%" * "loss_rate_%") AS sum_sq
    FROM veg_loss_rate_df
),
stats AS (
    SELECT
        avg_loss,
        -- population standard deviation
        sqrt( (sum_sq / n) - (avg_loss * avg_loss) ) AS stddev
    FROM agg
)
SELECT
    ROUND(stats.avg_loss, 4) AS average_loss_rate,
    SUM(CASE 
            WHEN v."loss_rate_%" < stats.avg_loss - stats.stddev THEN 1 
            ELSE 0 
        END) AS below_one_stddev_count,
    SUM(CASE 
            WHEN v."loss_rate_%" BETWEEN stats.avg_loss - stats.stddev 
                                      AND stats.avg_loss + stats.stddev THEN 1 
            ELSE 0 
        END) AS within_one_stddev_count,
    SUM(CASE 
            WHEN v."loss_rate_%" > stats.avg_loss + stats.stddev THEN 1 
            ELSE 0 
        END) AS above_one_stddev_count
FROM veg_loss_rate_df AS v
CROSS JOIN stats;