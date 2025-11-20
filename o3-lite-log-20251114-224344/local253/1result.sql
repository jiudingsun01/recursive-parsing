/* 1. Clean the salary field, turning it into a pure numeric value (salary_num)         */
/* 2. Calculate the overall national-level average salary (national)                  */
/* 3. Work out each company’s average salary in the four requested cities              */
/* 4. Rank those companies within each city and keep only the Top-5                    */
/* 5. Show the requested columns                                                       */

WITH cleaned AS (   /* --- step 1 --------------------------------------------------- */
    SELECT
        Location,
        CompanyName,
        CAST(
              REPLACE(                              -- remove “₹”
              REPLACE(                              -- remove commas
              REPLACE(                              -- remove “/yr”
              REPLACE(Salary,'₹','')
              , ',', '')
              , '/yr','')
              , '/mo','')                          -- (safety in case “/mo” exists)
        AS REAL) AS salary_num
    FROM SalaryDataset
    WHERE Salary IS NOT NULL
),

national AS (       /* --- step 2 --------------------------------------------------- */
    SELECT AVG(salary_num) AS national_avg
    FROM cleaned
),

city_company_avg AS ( /* --- step 3 ------------------------------------------------- */
    SELECT
        Location,
        CompanyName,
        AVG(salary_num) AS avg_salary_state
    FROM cleaned
    WHERE Location IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
    GROUP BY Location, CompanyName
),

ranked AS (         /* --- step 4 --------------------------------------------------- */
    SELECT
        Location,
        CompanyName,
        avg_salary_state,
        ROW_NUMBER() OVER (PARTITION BY Location
                           ORDER BY avg_salary_state DESC) AS rn
    FROM city_company_avg
)

SELECT               /* --- step 5 (final output) ----------------------------------- */
    r.Location                                       AS "Location",
    r.CompanyName                                    AS "Company Name",
    ROUND(r.avg_salary_state,4)                      AS "Average Salary in State",
    ROUND(n.national_avg,4)                          AS "Average Salary in Country"
FROM ranked r
CROSS JOIN national n
WHERE r.rn <= 5
ORDER BY r.Location,
         r.avg_salary_state DESC;