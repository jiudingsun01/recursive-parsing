WITH stats AS (
    SELECT
        ROUND(AVG("loss_rate_%"), 4) AS avg_loss_rate,
        ROUND(
            SQRT(AVG("loss_rate_%"
                    * "loss_rate_%") - AVG("loss_rate_%")
                    * AVG("loss_rate_%")), 4) AS std_dev
    FROM "veg_loss_rate_df"
),
labeled AS (
    SELECT
        v."item_code",
        v."loss_rate_%",
        CASE
            WHEN v."loss_rate_%" < s.avg_loss_rate - s.std_dev THEN 'below'
            WHEN v."loss_rate_%" > s.avg_loss_rate + s.std_dev THEN 'above'
            ELSE 'within_one_std'
        END AS category
    FROM "veg_loss_rate_df" v
    CROSS JOIN stats s
)
SELECT
    s.avg_loss_rate                                AS average_loss_rate,
    s.std_dev                                      AS standard_deviation,
    SUM(CASE WHEN l.category = 'below'           THEN 1 ELSE 0 END) AS count_below_one_std,
    SUM(CASE WHEN l.category = 'within_one_std'  THEN 1 ELSE 0 END) AS count_within_one_std,
    SUM(CASE WHEN l.category = 'above'           THEN 1 ELSE 0 END) AS count_above_one_std
FROM stats s
CROSS JOIN labeled l;