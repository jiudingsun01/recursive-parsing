WITH monthly_interest AS (
    /* 1. keep the required months and calculate the average composition
          for every interest as composition / index_value               */
    SELECT
        printf('%04d-%02d-01', CAST(_year AS INTEGER), CAST(_month AS INTEGER))  AS month_date,
        interest_id,
        composition * 1.0 / NULLIF(index_value,0)                               AS avg_comp          -- avoid divide-by-zero
    FROM interest_metrics
    WHERE ( _year = 2018 AND _month BETWEEN 9 AND 12 )
          OR ( _year = 2019 AND _month BETWEEN 1 AND 8 )
),
monthly_max AS (
    /* 2. rank interests inside each month by their avg_comp and
          keep the highest one (rn = 1)                                         */
    SELECT
        month_date,
        interest_id,
        avg_comp                       AS max_index_comp,
        ROW_NUMBER() OVER (
               PARTITION BY month_date
               ORDER BY      avg_comp DESC
        )                              AS rn
    FROM monthly_interest
),
top_interest_per_month AS (
    /* 3. only the monthly winner                                              */
    SELECT
        month_date,
        interest_id,
        max_index_comp
    FROM monthly_max
    WHERE rn = 1
)
/* 4. final presentation with rolling average and lags                         */
SELECT
       t.month_date                                           AS date,
       COALESCE(im.interest_name,
                CAST(t.interest_id AS TEXT))                  AS interest_name,
       ROUND(t.max_index_comp,4)                              AS max_index_composition,
       ROUND(AVG(t.max_index_comp) OVER (
                 ORDER BY t.month_date
                 ROWS BETWEEN 2 PRECEDING AND CURRENT ROW),4) AS rolling_average_3m,

       LAG( COALESCE(im.interest_name,
                     CAST(t.interest_id AS TEXT)),1)
             OVER (ORDER BY t.month_date)                     AS prev_interest_name,
       ROUND( LAG(t.max_index_comp,1)
             OVER (ORDER BY t.month_date),4)                  AS prev_max_index_composition,

       LAG( COALESCE(im.interest_name,
                     CAST(t.interest_id AS TEXT)),2)
             OVER (ORDER BY t.month_date)                     AS prev2_interest_name,
       ROUND( LAG(t.max_index_comp,2)
             OVER (ORDER BY t.month_date),4)                  AS prev2_max_index_composition

FROM     top_interest_per_month  t
LEFT JOIN interest_map           im
       ON im.id = CAST(t.interest_id AS INTEGER)
ORDER BY t.month_date;