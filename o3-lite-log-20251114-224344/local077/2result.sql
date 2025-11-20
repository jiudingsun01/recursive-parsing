WITH filtered AS (
    -- keep only Sep-2018 to Aug-2019 and pre-calculate composition / index_value
    SELECT
        _year,
        _month,
        month_year,
        interest_id,
        composition / NULLIF(index_value, 0)                AS comp_ratio
    FROM interest_metrics
    WHERE (_year = 2018 AND _month >= 9)
       OR (_year = 2019 AND _month <= 8)
),
monthly_interest_avg AS (
    -- average the ratio for every interest each month
    SELECT
        _year,
        _month,
        month_year,
        interest_id,
        AVG(comp_ratio)                                     AS avg_comp_ratio
    FROM filtered
    GROUP BY _year, _month, month_year, interest_id
),
monthly_top AS (
    -- find the interest with the highest average composition ratio each month
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY _year, _month
                           ORDER BY avg_comp_ratio DESC)    AS rn
    FROM monthly_interest_avg
),
top_interest AS (
    -- keep only the top (rn = 1) per month
    SELECT
        _year,
        _month,
        month_year,
        interest_id,
        avg_comp_ratio                                     AS max_index_comp
    FROM monthly_top
    WHERE rn = 1
),
top_interest_named AS (
    -- attach interest names and create a real date for ordering
    SELECT
        ti._year,
        ti._month,
        ti.month_year,
        im.interest_name,
        ti.max_index_comp,
        date(ti._year || '-' || printf('%02d', ti._month) || '-01') AS month_date
    FROM top_interest ti
    JOIN interest_map  im
      ON im.id = ti.interest_id
),
final AS (
    -- add 3-month rolling average and lag (1 & 2 months) info
    SELECT
        month_year                                         AS date,
        interest_name,
        ROUND(max_index_comp, 4)                           AS max_index_comp,
        ROUND(AVG(max_index_comp) OVER (ORDER BY month_date
                                        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 4)
                                                          AS rolling_avg_3m,
        LAG(interest_name, 1)  OVER (ORDER BY month_date)  AS prev_month_interest,
        ROUND(LAG(max_index_comp, 1) OVER (ORDER BY month_date), 4)
                                                          AS prev_month_max_index_comp,
        LAG(interest_name, 2)  OVER (ORDER BY month_date)  AS prev2_month_interest,
        ROUND(LAG(max_index_comp, 2) OVER (ORDER BY month_date), 4)
                                                          AS prev2_month_max_index_comp
    FROM top_interest_named
)
SELECT *
FROM final
ORDER BY date;