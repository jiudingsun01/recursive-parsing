WITH stats AS (  -- calculate average and standard deviation of loss rates
    SELECT
        AVG("loss_rate_%")                                                  AS avg_loss_rate,
        sqrt( AVG("loss_rate_%" * "loss_rate_%") -
              AVG("loss_rate_%") * AVG("loss_rate_%") )                     AS stddev_loss_rate
    FROM "veg_loss_rate_df"
),
categorized AS (  -- classify each item relative to ±1 standard deviation from the average
    SELECT
        v."loss_rate_%",
        CASE
            WHEN v."loss_rate_%" < s.avg_loss_rate - s.stddev_loss_rate THEN 'below_1_std'
            WHEN v."loss_rate_%" > s.avg_loss_rate + s.stddev_loss_rate THEN 'above_1_std'
            ELSE 'within_1_std'
        END AS category
    FROM "veg_loss_rate_df" v
    CROSS JOIN stats s
)
SELECT
    ROUND((SELECT avg_loss_rate FROM stats), 4)         AS avg_loss_rate,
    SUM(CASE WHEN category = 'below_1_std'  THEN 1 ELSE 0 END) AS count_below_one_std,
    SUM(CASE WHEN category = 'within_1_std' THEN 1 ELSE 0 END) AS count_within_one_std,
    SUM(CASE WHEN category = 'above_1_std'  THEN 1 ELSE 0 END) AS count_above_one_std
FROM categorized;