WITH cleaned AS (
    /* 1. Remove non–numeric characters and convert salary to a number */
    SELECT
        "CompanyName",
        "Location",
        CAST(
            REPLACE(
                REPLACE(
                    REPLACE("Salary", '₹', ''),   -- currency symbol
                ',', ''),                         -- thousands separator
            '/yr', '')                            -- time unit
        AS REAL)  AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
),

/* 2. National-level (all cities) average salary per company */
country_avg AS (
    SELECT
        "CompanyName",
        AVG(salary_num) AS avg_salary_country
    FROM cleaned
    GROUP BY "CompanyName"
),

/* 3. City-level average salary for the four required locations */
city_avg AS (
    SELECT
        "Location",
        "CompanyName",
        AVG(salary_num) AS avg_salary_city
    FROM cleaned
    WHERE "Location" IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
    GROUP BY "Location", "CompanyName"
),

/* 4. Rank companies by average salary within each city */
ranked AS (
    SELECT
        c."Location",
        c."CompanyName",
        c.avg_salary_city,
        ca.avg_salary_country,
        ROW_NUMBER() OVER (
            PARTITION BY c."Location"
            ORDER BY c.avg_salary_city DESC
        ) AS rn
    FROM city_avg  AS c
    JOIN country_avg AS ca
      ON c."CompanyName" = ca."CompanyName"
)

/* 5. Return the top 5 companies for each of the four locations */
SELECT
    "Location",
    "CompanyName",
    ROUND(avg_salary_city, 4)   AS "Average Salary in State",
    ROUND(avg_salary_country,4) AS "Average Salary in Country"
FROM ranked
WHERE rn <= 5
ORDER BY "Location",
         avg_salary_city DESC;