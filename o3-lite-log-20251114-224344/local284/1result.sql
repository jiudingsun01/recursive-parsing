WITH stats AS (
    /* Calculate the average and sample standard deviation of the loss rates */
    SELECT
        AVG("loss_rate_%")                                               AS avg_loss_rate,
        /*  √( E[x²] – (E[x])² )  */
        sqrt(
            AVG(("loss_rate_%") * ("loss_rate_%"))
            - AVG("loss_rate_%") * AVG("loss_rate_%")
        )                                                                AS stddev_loss_rate
    FROM veg_loss_rate_df
),
classified AS (
    /* Classify each item relative to one standard deviation from the mean */
    SELECT
        CASE
            WHEN v."loss_rate_%" <  s.avg_loss_rate - s.stddev_loss_rate THEN 'below'
            WHEN v."loss_rate_%" >  s.avg_loss_rate + s.stddev_loss_rate THEN 'above'
            ELSE                                                          'within'
        END                                                              AS category
    FROM veg_loss_rate_df v
    CROSS JOIN stats s
),
counts AS (
    /* Aggregate the counts for each category */
    SELECT
        SUM(CASE WHEN category = 'below'  THEN 1 ELSE 0 END) AS below_stddev_count,
        SUM(CASE WHEN category = 'within' THEN 1 ELSE 0 END) AS within_stddev_count,
        SUM(CASE WHEN category = 'above'  THEN 1 ELSE 0 END) AS above_stddev_count
    FROM classified
)
/* Final report */
SELECT
    ROUND(s.avg_loss_rate, 4) AS average_loss_rate,
    c.below_stddev_count,
    c.within_stddev_count,
    c.above_stddev_count
FROM stats s
CROSS JOIN counts c;