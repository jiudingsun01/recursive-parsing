/*  1. Identify the ICD-10 codes whose descriptions contain
      a) the word “discharge” (excluding the three unwanted phrases) and
      b) the word “vehicle”.                                           */

WITH discharge_codes AS (
    SELECT  "Code"
    FROM    DEATH.DEATH.ICD10CODE
    WHERE   LOWER("Description") LIKE '%discharge%'
      AND   LOWER("Description") NOT LIKE '%urethral discharge%'
      AND   LOWER("Description") NOT LIKE '%discharge of firework%'
      AND   LOWER("Description") NOT LIKE '%legal intervention involving firearm discharge%'
),
vehicle_codes AS (
    SELECT  "Code"
    FROM    DEATH.DEATH.ICD10CODE
    WHERE   LOWER("Description") LIKE '%vehicle%'
),

/* 2. Keep white decedents only (RaceRecode3 = 1) and retain
      deaths whose ICD-10 code is in either of the two sets above.    */
deaths_labeled AS (
    SELECT
        dr."AgeRecode12",
        dr."Icd10Code",
        CASE
            WHEN dc."Code" IS NOT NULL THEN 'discharge'
            WHEN vc."Code" IS NOT NULL THEN 'vehicle'
        END AS category
    FROM DEATH.DEATH.DEATHRECORDS dr
         LEFT JOIN discharge_codes dc
                ON dr."Icd10Code" = dc."Code"
         LEFT JOIN vehicle_codes   vc
                ON dr."Icd10Code" = vc."Code"
    WHERE dr."RaceRecode3" = 1                -- white
      AND (dc."Code" IS NOT NULL OR vc."Code" IS NOT NULL)
),

/* 3. Count deaths per (age-group, ICD-10 code, category).             */
deaths_per_code_age AS (
    SELECT
        "AgeRecode12",
        category,
        "Icd10Code",
        COUNT(*) AS deaths
    FROM   deaths_labeled
    GROUP  BY "AgeRecode12", category, "Icd10Code"
),

/* 4. For each age group and category, take the average
      deaths across all relevant ICD-10 codes.                        */
avg_deaths AS (
    SELECT
        "AgeRecode12",
        category,
        AVG(deaths) AS avg_deaths
    FROM   deaths_per_code_age
    GROUP  BY "AgeRecode12", category
),

/* 5. Pivot the categories side-by-side.                               */
pivoted AS (
    SELECT
        "AgeRecode12",
        MAX(CASE WHEN category = 'discharge' THEN avg_deaths END) AS discharge_avg_deaths,
        MAX(CASE WHEN category = 'vehicle'   THEN avg_deaths END) AS vehicle_avg_deaths
    FROM   avg_deaths
    GROUP  BY "AgeRecode12"
)

/* 6. Join to age-group descriptions and compute the difference.       */
SELECT
    ar."Description"                                          AS "Age_Group",
    ROUND(p.discharge_avg_deaths, 4)                          AS "Avg_Deaths_Discharge",
    ROUND(p.vehicle_avg_deaths,   4)                          AS "Avg_Deaths_Vehicle",
    ROUND(p.discharge_avg_deaths - p.vehicle_avg_deaths, 4)   AS "Difference_Discharge_Minus_Vehicle"
FROM        pivoted p
LEFT JOIN   DEATH.DEATH.AGERECODE12 ar
       ON   p."AgeRecode12" = ar."Code"
ORDER BY    p."AgeRecode12";