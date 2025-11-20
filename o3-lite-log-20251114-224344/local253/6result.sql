/* 1. Clean the “Salary” field by stripping out non-numeric characters,
      convert it to a REAL number.
   2. Find the average salary per company in each of the four requested cities.
   3. Keep only the TOP 5 companies (by average salary) for every city.
   4. Compute the overall-country (national) average salary.
   5. Present the required columns.                                         */

WITH cleaned AS (
    SELECT
        "CompanyName",
        "Location",
        /* remove the rupee sign, commas, “/yr”, trim spaces, then cast */
        CAST(
            TRIM(
                REPLACE(
                    REPLACE(
                        REPLACE("Salary", '₹', ''),
                    ',', ''),
                '/yr', '')
            ) AS REAL
        ) AS numeric_salary
    FROM "SalaryDataset"
    WHERE "Location" IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
          AND "Salary" IS NOT NULL
),

city_company_avg AS (
    SELECT
        "Location",
        "CompanyName",
        AVG(numeric_salary) AS avg_salary_city
    FROM cleaned
    GROUP BY "Location", "CompanyName"
),

top5_each_city AS (
    SELECT
        "Location",
        "CompanyName",
        avg_salary_city
    FROM (
        SELECT
            "Location",
            "CompanyName",
            avg_salary_city,
            ROW_NUMBER() OVER (
                PARTITION BY "Location"
                ORDER BY avg_salary_city DESC
            ) AS rn
        FROM city_company_avg
    )
    WHERE rn <= 5
),

national_avg AS (
    SELECT
        AVG(
            CAST(
                TRIM(
                    REPLACE(
                        REPLACE(
                            REPLACE("Salary", '₹', ''),
                        ',', ''),
                    '/yr', '')
                ) AS REAL
            )
        ) AS avg_salary_country
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
)

SELECT
    t."Location"                        AS "Location",
    t."CompanyName"                     AS "Company Name",
    ROUND(t.avg_salary_city, 4)         AS "Average Salary in State",
    ROUND(n.avg_salary_country, 4)      AS "Average Salary in Country"
FROM top5_each_city AS t
CROSS JOIN national_avg  AS n          /* same national avg for every row */
ORDER BY
    t."Location",
    t.avg_salary_city DESC;