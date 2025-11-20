WITH jan_entries AS (
    -- 1. All city–country insertions that happened in January 2022
    SELECT
        country_code_2,
        date("insert_date")          AS ins_date,   -- strip any time part
        COUNT(*)                     AS entries_in_day
    FROM cities
    WHERE date("insert_date") BETWEEN '2022-01-01' AND '2022-01-31'
    GROUP BY country_code_2, ins_date
),
countries_with_9 AS (
    -- 2. Countries that have insertions on exactly nine distinct days
    SELECT country_code_2
    FROM jan_entries
    GROUP BY country_code_2
    HAVING COUNT(DISTINCT ins_date) = 9
),
country_dates AS (
    -- 3. For the country(ies) above, list the nine insert-dates with helpers for streak calc
    SELECT
        country_code_2,
        ins_date,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY ins_date) AS rn,
        julianday(ins_date)                                              AS jd
    FROM jan_entries
    WHERE country_code_2 IN (SELECT country_code_2 FROM countries_with_9)
),
streaks AS (
    -- 4. Identify consecutive-day groups via (jd - rn) trick
    SELECT
        country_code_2,
        ins_date,
        jd - rn                      AS grp_key
    FROM country_dates
),
streak_groups AS (
    -- 5. Aggregate into streaks
    SELECT
        country_code_2,
        MIN(ins_date)                AS start_date,
        MAX(ins_date)                AS end_date,
        COUNT(*)                     AS days_in_streak
    FROM streaks
    GROUP BY country_code_2, grp_key
),
longest_streak AS (
    -- 6. Pick the longest streak for the country
    SELECT *
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY days_in_streak DESC, start_date) AS rnk
        FROM streak_groups
    )
    WHERE rnk = 1
),
entries_in_streak AS (
    -- 7. Count all rows & capital rows within that streak
    SELECT
        ls.country_code_2,
        ls.start_date,
        ls.end_date,
        COUNT(*)                                        AS total_entries,
        SUM(CASE WHEN c.capital = 1 THEN 1 ELSE 0 END) AS capital_entries
    FROM longest_streak ls
    JOIN cities c
      ON c.country_code_2 = ls.country_code_2
     AND date(c.insert_date) BETWEEN ls.start_date AND ls.end_date
    GROUP BY ls.country_code_2, ls.start_date, ls.end_date
)
-- 8. Final answer: country name, streak window and proportion of capital-city rows
SELECT
    cc.country_name                                    AS country,
    e.start_date,
    e.end_date,
    e.total_entries,
    e.capital_entries,
    ROUND(1.0 * e.capital_entries / e.total_entries, 4) AS proportion_capital_entries
FROM entries_in_streak e
JOIN cities_countries cc
  ON cc.country_code_2 = e.country_code_2;