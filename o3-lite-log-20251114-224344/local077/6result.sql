WITH filtered AS (
    /* 1. keep only Sep-2018 to Aug-2019 and work out composition ÷ index_value */
    SELECT  CAST(_year  AS INTEGER) AS yr,
            CAST(_month AS INTEGER) AS mo,
            month_year,
            CAST(interest_id AS INTEGER)               AS interest_id,
            composition / index_value                  AS comp_ratio
    FROM    interest_metrics
    WHERE   (_year  > 2018 OR (_year = 2018 AND _month >= 9))
      AND   (_year  < 2019 OR (_year = 2019 AND _month <= 8))
),
ranked AS (
    /* 2. find the highest ratio (max index composition) each month */
    SELECT  yr, mo, month_year, interest_id, comp_ratio,
            ROW_NUMBER() OVER (PARTITION BY yr, mo
                               ORDER BY comp_ratio DESC) AS rn
    FROM    filtered
),
monthly_max AS (
    SELECT  yr, mo, month_year, interest_id,
            comp_ratio AS max_comp
    FROM    ranked
    WHERE   rn = 1
),
named AS (
    /* 3. attach the interest name */
    SELECT  yr, mo, month_year,
            im.interest_name,
            max_comp
    FROM    monthly_max mm
    LEFT JOIN interest_map im
           ON im.id = mm.interest_id
),
ordered AS (
    /* 4. put the months in sequence and create 3-month rolling average */
    SELECT  month_year,
            yr, mo,
            interest_name,
            max_comp,
            ROW_NUMBER() OVER (ORDER BY yr, mo)                  AS seq,
            AVG(max_comp) OVER (ORDER BY yr, mo
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
                                                            AS rolling_avg
    FROM    named
),
final AS (
    /* 5. bring in the top interests from one and two months ago */
    SELECT  o.month_year                        AS date,
            o.interest_name                     AS top_interest,
            ROUND(o.max_comp,4)                 AS max_index_composition,
            ROUND(o.rolling_avg,4)              AS rolling_average_3m,
            p1.interest_name                    AS prev1_interest,
            ROUND(p1.max_comp,4)                AS prev1_max_index_composition,
            p2.interest_name                    AS prev2_interest,
            ROUND(p2.max_comp,4)                AS prev2_max_index_composition
    FROM    ordered o
    LEFT JOIN ordered p1 ON p1.seq = o.seq - 1
    LEFT JOIN ordered p2 ON p2.seq = o.seq - 2
    ORDER BY o.yr, o.mo
)
SELECT * FROM final;