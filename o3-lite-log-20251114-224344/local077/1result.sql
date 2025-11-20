WITH month_interest AS (
    /* 1.  calculate avg composition (= composition / index_value) for every
          interest in every month between Sep-2018 and Aug-2019                */
    SELECT
        CAST(_year  AS INTEGER)                 AS yr,
        CAST(_month AS INTEGER)                 AS mo,
        month_year,
        CAST(interest_id AS INTEGER)            AS interest_id,
        AVG(composition / NULLIF(index_value,0)) AS avg_comp
    FROM interest_metrics
    WHERE ( _year  = 2018 AND _month BETWEEN 9  AND 12 )
       OR ( _year  = 2019 AND _month BETWEEN 1  AND 8  )
    GROUP BY yr, mo, month_year, interest_id
),
month_top AS (
    /* 2. pick the interest with the highest average composition each month   */
    SELECT
        yr, mo, month_year, interest_id, avg_comp,
        ROW_NUMBER() OVER (PARTITION BY yr, mo ORDER BY avg_comp DESC) AS rn
    FROM month_interest
),
monthly_max AS (
    SELECT
        yr, mo, month_year,
        interest_id,
        avg_comp  AS max_index_comp          -- monthly maximum
    FROM month_top
    WHERE rn = 1
),
monthly_max_named AS (
    /* 3. bring in the interest name                                           */
    SELECT
        m.*,
        im.interest_name
    FROM monthly_max m
    JOIN interest_map im
      ON im.id = m.interest_id
),
rolling_calc AS (
    /* 4. compute three-month rolling average of the monthly maxima
          and pull previous-month leaders using window functions              */
    SELECT
        mmn.*,
        /* three-month rolling average (current + 2 previous months) */
        (SELECT AVG(mm2.max_index_comp)
         FROM monthly_max mm2
         WHERE (mm2.yr * 12 + mm2.mo) BETWEEN (mmn.yr * 12 + mmn.mo - 2)
                                           AND (mmn.yr * 12 + mmn.mo)
        ) AS rolling_avg,
        LAG(mmn.interest_name,1)  OVER (ORDER BY mmn.yr, mmn.mo) AS prev1_interest,
        LAG(mmn.max_index_comp,1) OVER (ORDER BY mmn.yr, mmn.mo) AS prev1_comp,
        LAG(mmn.interest_name,2)  OVER (ORDER BY mmn.yr, mmn.mo) AS prev2_interest,
        LAG(mmn.max_index_comp,2) OVER (ORDER BY mmn.yr, mmn.mo) AS prev2_comp
    FROM monthly_max_named mmn
)
SELECT
    month_year                         AS date,
    interest_name,
    ROUND(max_index_comp, 4)           AS max_index_composition,
    ROUND(rolling_avg, 4)              AS rolling_avg,
    prev1_interest,
    ROUND(prev1_comp, 4)               AS prev1_max_index_composition,
    prev2_interest,
    ROUND(prev2_comp, 4)               AS prev2_max_index_composition
FROM rolling_calc
ORDER BY yr, mo;