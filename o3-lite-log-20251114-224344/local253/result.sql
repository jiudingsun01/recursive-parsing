WITH cleaned AS (           -- 1. remove currency symbol, commas, “/yr” text, convert to number
    SELECT
        "CompanyName",
        TRIM("Location")   AS Location,
        CAST(
             REPLACE(                         -- currency symbol
             REPLACE(                         -- commas
             REPLACE(                         -- “/yr”
             REPLACE("Salary", '₹', ''), 
             ',', ''), 
             '/yr', ''), 
             '/year','')                      -- (in case “/year” is used)
        AS REAL)          AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
),

-- 2. average salary per company in the required four cities
location_avg AS (
    SELECT
        Location,
        CompanyName,
        AVG(salary_num) AS avg_salary_location
    FROM cleaned
    WHERE Location IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
    GROUP BY Location, CompanyName
),

-- 3. national-level average salary per company (all rows)
national_avg AS (
    SELECT
        CompanyName,
        AVG(salary_num) AS avg_salary_national
    FROM cleaned
    GROUP BY CompanyName
),

-- 4. rank companies inside each city by their city-level average salary
ranked AS (
    SELECT
        la.*,
        ROW_NUMBER() OVER (PARTITION BY la.Location 
                           ORDER BY la.avg_salary_location DESC) AS rn
    FROM location_avg AS la
)

-- 5. pick top-5 companies per city and attach national averages
SELECT
    r.Location                                               AS "Location",
    r.CompanyName                                            AS "Company Name",
    ROUND(r.avg_salary_location, 4)                          AS "Average Salary in State",
    ROUND(n.avg_salary_national, 4)                          AS "Average Salary in Country"
FROM ranked AS r
JOIN national_avg AS n  USING (CompanyName)
WHERE r.rn <= 5
ORDER BY
    r.Location,
    r.avg_salary_location DESC;