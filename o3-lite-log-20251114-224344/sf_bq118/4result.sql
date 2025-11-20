WITH 

/* 1.  ICD-10 codes that contain “discharge”, excluding the three specified phrases */
discharge_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%discharge%'
      AND LOWER("Description") NOT LIKE 'urethral discharge%'
      AND LOWER("Description") NOT LIKE 'discharge of firework%'
      AND LOWER("Description") NOT LIKE 'legal intervention involving firearm discharge%'
),

/* 2.  ICD-10 codes that contain “vehicle” */
vehicle_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%vehicle%'
),

/* 3.  Death counts by age-group & ICD-10 code for “discharge”-related deaths (White only) */
discharge_deaths AS (
    SELECT
        DR."AgeRecode12",
        DR."Icd10Code",
        COUNT(*) AS death_count
    FROM DEATH.DEATH."DEATHRECORDS"  DR
    JOIN discharge_codes DC
        ON DR."Icd10Code" = DC."Code"
    WHERE DR."RaceRecode3" = 1          -- White
    GROUP BY DR."AgeRecode12", DR."Icd10Code"
),

/* 4.  Death counts by age-group & ICD-10 code for “vehicle”-related deaths (White only) */
vehicle_deaths AS (
    SELECT
        DR."AgeRecode12",
        DR."Icd10Code",
        COUNT(*) AS death_count
    FROM DEATH.DEATH."DEATHRECORDS"  DR
    JOIN vehicle_codes VC
        ON DR."Icd10Code" = VC."Code"
    WHERE DR."RaceRecode3" = 1          -- White
    GROUP BY DR."AgeRecode12", DR."Icd10Code"
),

/* 5.  Average deaths per ICD-10 code within each age group */
discharge_avg AS (
    SELECT
        "AgeRecode12",
        AVG(death_count) AS avg_deaths_discharge
    FROM discharge_deaths
    GROUP BY "AgeRecode12"
),
vehicle_avg AS (
    SELECT
        "AgeRecode12",
        AVG(death_count) AS avg_deaths_vehicle
    FROM vehicle_deaths
    GROUP BY "AgeRecode12"
)

/* 6.  Final result: difference in averages (discharge – vehicle) by age group */
SELECT
    AR12."Description"                                       AS "Age_Group",
    ROUND(COALESCE(D.avg_deaths_discharge,0) 
        - COALESCE(V.avg_deaths_vehicle,0), 4)               AS "Difference_in_Avg_Deaths",
    COALESCE(D.avg_deaths_discharge,0)                       AS "Avg_Deaths_Discharge",
    COALESCE(V.avg_deaths_vehicle,0)                         AS "Avg_Deaths_Vehicle"
FROM DEATH.DEATH."AGERECODE12" AR12
LEFT JOIN discharge_avg D
       ON AR12."Code" = D."AgeRecode12"
LEFT JOIN vehicle_avg   V
       ON AR12."Code" = V."AgeRecode12"
ORDER BY AR12."Code";