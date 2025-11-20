/* 1) Clean the salary column by stripping non–numeric characters and casting to a number
   2) Work out the average salary for every company inside each of the four cities
   3) Rank those averages and keep the best-paid five companies per city
   4) Compute the national (all–India) average salary for every company
   5) Join the two result-sets to compare city-level vs. country-level figures           */

WITH cleaned AS (
    SELECT
        "CompanyName",
        TRIM("Location")                     AS Location,
        CAST(
              REPLACE(
                REPLACE(
                  REPLACE(
                    REPLACE(
                      REPLACE("Salary",'₹','')  -- remove currency sign
                    ,',','')                    -- remove digit-group commas
                  ,'/yr','')                    -- remove “/yr”
                ,'/','')                       -- remove any remaining “/”
              ,'yr','')                        -- remove stray “yr”
        AS REAL)                              AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
),
/* average salary for every company in each of the four requested cities */
city_avg AS (
    SELECT
        Location,
        CompanyName,
        AVG(salary_num)  AS avg_salary_city
    FROM cleaned
    WHERE Location IN ('Mumbai','Pune','New Delhi','Hyderabad')
    GROUP BY Location, CompanyName
),
/* rank to keep only the top-five companies per city */
city_top5 AS (
    SELECT
        Location,
        CompanyName,
        avg_salary_city,
        ROW_NUMBER() OVER (PARTITION BY Location ORDER BY avg_salary_city DESC) AS rn
    FROM city_avg
),
/* company-wide national average salaries */
national_avg AS (
    SELECT
        CompanyName,
        AVG(salary_num) AS avg_salary_country
    FROM cleaned
    GROUP BY CompanyName
)

/* final report */
SELECT
    ct.Location                                         AS "Location",
    ct.CompanyName                                      AS "Company Name",
    ROUND(ct.avg_salary_city,4)                         AS "Average Salary in State",
    ROUND(na.avg_salary_country,4)                      AS "Average Salary in Country"
FROM       city_top5  AS ct
INNER JOIN national_avg AS na
        ON ct.CompanyName = na.CompanyName
WHERE ct.rn <= 5
ORDER BY ct.Location,
         ct.avg_salary_city DESC;