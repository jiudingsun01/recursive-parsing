WITH stats AS (
    /* calculate the average loss rate and variance */
    SELECT 
        AVG("loss_rate_%")                                    AS avg_loss_rate,
        AVG("loss_rate_%""loss_rate_%") 
        - AVG("loss_rate_%") * AVG("loss_rate_%")             AS variance
    FROM "veg_loss_rate_df"
),
item_diff AS (
    /* bring the stats next to each item and work out the distance from the mean */
    SELECT 
        v."item_code",
        v."loss_rate_%"                                       AS loss_rate,
        s.avg_loss_rate,
        s.variance,
        v."loss_rate_%" - s.avg_loss_rate                     AS diff
    FROM "veg_loss_rate_df" v
    CROSS JOIN stats s
)
SELECT
    avg_loss_rate,
    SUM(CASE WHEN (diff * diff) >  variance AND diff < 0  THEN 1 ELSE 0 END) AS count_below_one_std_dev,
    SUM(CASE WHEN (diff * diff) <= variance               THEN 1 ELSE 0 END) AS count_within_one_std_dev,
    SUM(CASE WHEN (diff * diff) >  variance AND diff > 0  THEN 1 ELSE 0 END) AS count_above_one_std_dev
FROM item_diff;