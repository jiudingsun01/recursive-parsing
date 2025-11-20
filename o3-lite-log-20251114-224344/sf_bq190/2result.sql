WITH filtered_users AS (
    /* Users who signed up between 1-Jan-2019 and 30-Apr-2022 (inclusive)  */
    SELECT 
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE 
        TO_TIMESTAMP_LTZ("created_at" / 1000000) >= '2019-01-01' 
        AND TO_TIMESTAMP_LTZ("created_at" / 1000000) <= '2022-04-30'
        AND "gender" IN ('M','F')          -- keep only male / female
), age_extremes AS (
    /*  Minimum and maximum age per gender within the filtered cohort  */
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
)
SELECT
    ae."gender",
    ae.min_age                                  AS youngest_age,
    COUNT(CASE WHEN fu."age" = ae.min_age THEN 1 END) AS youngest_user_count,
    ae.max_age                                  AS oldest_age,
    COUNT(CASE WHEN fu."age" = ae.max_age THEN 1 END) AS oldest_user_count
FROM age_extremes ae
JOIN filtered_users fu
  ON fu."gender" = ae."gender"
GROUP BY 
    ae."gender",
    ae.min_age,
    ae.max_age
ORDER BY 
    ae."gender";