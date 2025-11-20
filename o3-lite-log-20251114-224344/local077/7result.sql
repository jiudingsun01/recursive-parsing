WITH filtered AS (
    /* 1. keep only Sep-2018 to Aug-2019 and work out the “average composition” */
    SELECT
        CAST(_year  AS INTEGER)       AS yr,
        CAST(_month AS INTEGER)       AS mn,
        month_year,
        interest_id,
        composition / index_value     AS avg_comp      -- “average composition”
    FROM interest_metrics
    WHERE (_year = 2018 AND _month >= 9)
       OR (_year = 2019 AND _month <= 8)
),
ranked AS (
    /* 2. rank interests inside each month on that metric */
    SELECT
        yr, mn, month_year, interest_id, avg_comp,
        ROW_NUMBER() OVER (PARTITION BY yr, mn ORDER BY avg_comp DESC) AS rnk
    FROM filtered
),
monthly_max AS (
    /* 3. keep only the monthly winner */
    SELECT
        yr, mn, month_year,
        interest_id,
        avg_comp AS max_index_comp
    FROM ranked
    WHERE rnk = 1
),
named AS (
    /* 4. attach the interest name */
    SELECT
        m.yr,
        m.mn,
        m.month_year,
        i.interest_name,
        m.max_index_comp
    FROM monthly_max m
    LEFT JOIN interest_map i
      ON i.id = m.interest_id
),
calc AS (
    /* 5. rolling figures + look-backs */
    SELECT
        *,
        ROUND(
            AVG(max_index_comp)
            OVER (ORDER BY yr, mn ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
        ,4)                                                     AS rolling_avg_3m,
        LAG(interest_name, 1) OVER (ORDER BY yr, mn)            AS prev1_name,
        LAG(max_index_comp,1) OVER (ORDER BY yr, mn)            AS prev1_comp,
        LAG(interest_name, 2) OVER (ORDER BY yr, mn)            AS prev2_name,
        LAG(max_index_comp,2) OVER (ORDER BY yr, mn)            AS prev2_comp
    FROM named
)
SELECT
    month_year                             AS date,
    interest_name                          AS top_interest,
    ROUND(max_index_comp,4)                AS max_index_composition,
    rolling_avg_3m                         AS rolling_avg_3m,
    prev1_name                             AS top_interest_1_month_ago,
    ROUND(prev1_comp,4)                    AS max_index_comp_1_month_ago,
    prev2_name                             AS top_interest_2_months_ago,
    ROUND(prev2_comp,4)                    AS max_index_comp_2_months_ago
FROM calc
ORDER BY yr, mn;