/* -----------------------------------------------------------
   1. Clean the “Salary” field by stripping every non–numeric
      character (₹ , / , , , blanks, the “yr|mo|hr” suffixes).
      Convert the result to REAL so that it can be averaged.
   2. Compute each company’s average salary in the four
      requested cities.
   3. Rank those companies inside every city and keep only
      the TOP-5.
   4. Calculate the overall (national) average salary.
   5. Return, for every kept company, its city-average together
      with the national average.
   ----------------------------------------------------------- */
WITH cleaned AS (
    SELECT
        "CompanyName",
        "Location",
        CAST(
              REPLACE(
              REPLACE(
              REPLACE(
              REPLACE(
              REPLACE(
                     TRIM("Salary")             -- original value
              , '₹'   , '' )                   -- currency sign
              , ','   , '' )                   -- thousands comma
              , '/yr' , '' )                   -- yearly suffix
              , '/mo' , '' )                   -- monthly suffix
              , '/hr' , '' )                   -- hourly suffix
        AS REAL)       AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
          AND TRIM("Salary") <> ''
),
/* ----------------------------------------------------------- */
city_company_avg AS (
    SELECT
        "Location",
        "CompanyName",
        AVG(salary_num) AS avg_salary_city
    FROM cleaned
    WHERE "Location" IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
    GROUP BY "Location", "CompanyName"
),
/* ----------------------------------------------------------- */
ranked AS (
    SELECT
        "Location",
        "CompanyName",
        avg_salary_city,
        ROW_NUMBER() OVER (
            PARTITION BY "Location"
            ORDER BY avg_salary_city DESC
        ) AS rn
    FROM city_company_avg
),
/* ----------------------------------------------------------- */
top5 AS (
    SELECT
        "Location",
        "CompanyName",
        avg_salary_city
    FROM ranked
    WHERE rn <= 5
),
/* ----------------------------------------------------------- */
national_avg AS (
    SELECT AVG(salary_num) AS avg_salary_country
    FROM cleaned
)
/* ----------------------------------------------------------- */
SELECT
    t."Location"                         AS "Location",
    t."CompanyName"                      AS "Company Name",
    ROUND(t.avg_salary_city, 4)          AS "Average Salary in State",
    ROUND(n.avg_salary_country, 4)       AS "Average Salary in Country"
FROM top5 AS t
CROSS JOIN national_avg AS n
ORDER BY
    t."Location",
    t.avg_salary_city DESC;