WITH cleaned AS (
    /* 1.  Remove the “₹”, “/yr”, and comma separators,
          then convert the resulting string to a numeric value */
    SELECT
        "CompanyName",
        TRIM("Location")           AS "Location",
        CAST(
             REPLACE(
               REPLACE(
                 REPLACE("Salary", '₹', ''),
               '/yr', ''),
             ',', '')               AS REAL)        AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
),
/* 2.  Average salary for every company in every requested city  */
company_city_avg AS (
    SELECT
        "Location",
        "CompanyName",
        AVG(salary_num)            AS avg_salary_city
    FROM cleaned
    WHERE "Location" IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
    GROUP BY "Location", "CompanyName"
),
/* 3.  National-level (all locations) average for every company */
company_national_avg AS (
    SELECT
        "CompanyName",
        AVG(salary_num)            AS avg_salary_country
    FROM cleaned
    GROUP BY "CompanyName"
),
/* 4.  Join the two averages and rank companies within each city */
ranked AS (
    SELECT
        cca."Location",
        cca."CompanyName",
        ROUND(cca.avg_salary_city,     4) AS avg_salary_city,
        ROUND(cna.avg_salary_country,  4) AS avg_salary_country,
        ROW_NUMBER() OVER (PARTITION BY cca."Location"
                           ORDER BY     cca.avg_salary_city DESC) AS rn
    FROM company_city_avg   AS cca
    JOIN company_national_avg AS cna
      ON cna."CompanyName" = cca."CompanyName"
)
/* 5.  Pick the top-5 companies for each of the four cities */
SELECT
    "Location",
    "CompanyName"                         AS "Company Name",
    avg_salary_city                       AS "Average Salary in State",
    avg_salary_country                    AS "Average Salary in Country"
FROM ranked
WHERE rn <= 5
ORDER BY "Location",
         avg_salary_city DESC,
         "CompanyName";