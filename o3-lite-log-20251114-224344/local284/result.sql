WITH stats AS (
    SELECT
        ROUND(AVG("loss_rate_%"), 4) AS avg_loss_rate,
        ROUND(
            -- population standard deviation: sqrt(E[x^2] - (E[x])^2)
            SQRT(AVG("loss_rate_%"
                     * "loss_rate_%") - AVG("loss_rate_%") * AVG("loss_rate_%")
            ), 4) AS stddev_loss_rate
    FROM "veg_loss_rate_df"
),
categorized AS (
    SELECT
        CASE
            WHEN v."loss_rate_%" < s.avg_loss_rate - s.stddev_loss_rate THEN 'below'
            WHEN v."loss_rate_%" > s.avg_loss_rate + s.stddev_loss_rate THEN 'above'
            ELSE 'within'
        END AS category
    FROM "veg_loss_rate_df" AS v
    CROSS JOIN stats AS s
)
SELECT
    s.avg_loss_rate,
    SUM(CASE WHEN c.category = 'below'  THEN 1 ELSE 0 END) AS below_count,
    SUM(CASE WHEN c.category = 'within' THEN 1 ELSE 0 END) AS within_1sd_count,
    SUM(CASE WHEN c.category = 'above'  THEN 1 ELSE 0 END) AS above_count
FROM categorized AS c
CROSS JOIN stats AS s;