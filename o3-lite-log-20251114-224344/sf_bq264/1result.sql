WITH filtered_users AS (
    SELECT 
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP_LTZ("created_at" / 1000000)) 
          BETWEEN '2019-01-01' AND '2022-04-30'
), 
age_bounds AS (
    SELECT 
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
),
age_groups AS (
    SELECT 
        CASE 
            WHEN fu."age" = ab.youngest_age THEN 'youngest'
            WHEN fu."age" = ab.oldest_age   THEN 'oldest'
        END AS age_group
    FROM filtered_users fu
    CROSS JOIN age_bounds ab
    WHERE fu."age" IN (ab.youngest_age, ab.oldest_age)
)
SELECT
    COUNT_IF(age_group = 'oldest')   AS "OLDEST_USER_COUNT",
    COUNT_IF(age_group = 'youngest') AS "YOUNGEST_USER_COUNT",
    COUNT_IF(age_group = 'oldest') - COUNT_IF(age_group = 'youngest') 
                                     AS "DIFFERENCE_IN_COUNTS"
FROM age_groups;