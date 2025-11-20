WITH monthly_interest AS (
    /* 1. work out the monthly “average composition” for every interest    */
    SELECT
        CAST(_year  AS INT)      AS yr,
        CAST(_month AS INT)      AS mn,
        month_year,
        interest_id,
        AVG(composition / NULLIF(index_value,0)) AS avg_comp           -- composition ÷ index_value
    FROM interest_metrics
    /*  only keep the period Sep-2018  →  Aug-2019                       */
    WHERE (_year  > 2018 OR (_year  = 2018 AND _month >= 9))
      AND (_year  < 2019 OR (_year  = 2019 AND _month <= 8))
    GROUP BY yr, mn, month_year, interest_id
),
/* 2. for every month, pick the interest with the highest avg_comp        */
monthly_max AS (
    SELECT
        mi.yr,
        mi.mn,
        mi.month_year,
        mi.interest_id,
        im.interest_name,
        mi.avg_comp AS max_index_composition
    FROM monthly_interest mi
    JOIN (
        SELECT yr, mn, MAX(avg_comp) AS max_avg_comp
        FROM monthly_interest
        GROUP BY yr, mn
    ) mx
      ON mx.yr = mi.yr AND mx.mn = mi.mn
     AND mx.max_avg_comp = mi.avg_comp
    JOIN interest_map im
      ON im.id = mi.interest_id
),
/* 3. add rolling metrics and previous-month winners                      */
ordered AS (
    SELECT
        yr,
        mn,
        month_year,
        interest_name,
        max_index_composition,
        /* 3-month rolling average of the monthly maxima                  */
        AVG(max_index_composition)
            OVER (ORDER BY yr, mn ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
            AS rolling_avg,
        /* previous month                                                 */
        LAG(interest_name,1)          OVER (ORDER BY yr, mn) AS prev1_interest,
        LAG(max_index_composition,1)  OVER (ORDER BY yr, mn) AS prev1_comp,
        /* two months ago                                                 */
        LAG(interest_name,2)          OVER (ORDER BY yr, mn) AS prev2_interest,
        LAG(max_index_composition,2)  OVER (ORDER BY yr, mn) AS prev2_comp
    FROM monthly_max
)
/* 4. final result                                                        */
SELECT
    month_year                 AS date,
    interest_name,
    ROUND(max_index_composition,4)         AS max_index_composition,
    ROUND(rolling_avg,4)                   AS rolling_avg_3m,
    prev1_interest,
    ROUND(prev1_comp,4)        AS prev1_max_index_composition,
    prev2_interest,
    ROUND(prev2_comp,4)        AS prev2_max_index_composition
FROM ordered
ORDER BY yr, mn;