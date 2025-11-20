WITH cleaned AS (
    /* 1. Remove non–numeric characters and convert salary to a numeric value */
    SELECT
        "CompanyName",
        "Location",
        CAST(
              REPLACE(
                REPLACE(
                  REPLACE(
                    REPLACE("Salary", '₹', ''),      -- remove rupee sign
                  ',', ''),                          -- remove thousands separator
                '/yr', ''),                          -- remove “/yr”
              '/mo', '')                             -- (in case any “/mo” slips in)
        AS REAL) AS salary_num
    FROM "SalaryDataset"
    WHERE "Salary" IS NOT NULL
),

/* 2. Average salary of every company in every individual location */
company_location_avg AS (
    SELECT
        "Location",
        "CompanyName",
        AVG(salary_num) AS avg_salary_location
    FROM cleaned
    GROUP BY "Location", "CompanyName"
),

/* 3. National-level (all locations) average salary for every company */
company_country_avg AS (
    SELECT
        "CompanyName",
        AVG(salary_num) AS avg_salary_country
    FROM cleaned
    GROUP BY "CompanyName"
),

/* 4. Combine the two averages and rank companies inside each requested city */
combined AS (
    SELECT
        cla."Location",
        cla."CompanyName",
        cla.avg_salary_location,
        cca.avg_salary_country,
        ROW_NUMBER() OVER (
            PARTITION BY cla."Location"
            ORDER BY cla.avg_salary_location DESC
        ) AS rnk
    FROM company_location_avg  AS cla
    JOIN company_country_avg   AS cca
      ON cla."CompanyName" = cca."CompanyName"
    WHERE cla."Location" IN ('Mumbai', 'Pune', 'New Delhi', 'Hyderabad')
)

/* 5. Pick the top 5 companies per location and present the result */
SELECT
    "Location",
    "CompanyName"                         AS "Company Name",
    ROUND(avg_salary_location , 2)        AS "Average Salary in State",
    ROUND(avg_salary_country , 2)         AS "Average Salary in Country"
FROM combined
WHERE rnk <= 5
ORDER BY "Location", avg_salary_location DESC;