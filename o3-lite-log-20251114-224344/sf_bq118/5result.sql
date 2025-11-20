WITH
/* 1. ICD-10 codes whose descriptions contain “discharge” (excluding the three unwanted ones) */
discharge_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%discharge%'
      AND LOWER("Description") NOT IN (
            'urethral discharge',
            'discharge of firework',
            'legal intervention involving firearm discharge'
      )
),

/* 2. ICD-10 codes whose descriptions contain “vehicle” */
vehicle_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%vehicle%'
),

/* 3. Death counts (white decedents only) by age group and ICD-10 code for “discharge” */
discharge_deaths AS (
    SELECT
        dr."AgeRecode27"      AS age_code,
        dr."Icd10Code",
        COUNT(*)              AS death_count
    FROM DEATH.DEATH."DEATHRECORDS" dr
    JOIN discharge_codes dc
      ON dr."Icd10Code" = dc."Code"
    WHERE dr."RaceRecode3" = 1          -- White race
    GROUP BY
        dr."AgeRecode27",
        dr."Icd10Code"
),

/* 4. Average deaths per ICD-10 code within each age group for “discharge” */
discharge_avg AS (
    SELECT
        age_code,
        AVG(death_count) AS avg_discharge_deaths
    FROM discharge_deaths
    GROUP BY age_code
),

/* 5. Death counts (white decedents only) by age group and ICD-10 code for “vehicle” */
vehicle_deaths AS (
    SELECT
        dr."AgeRecode27"      AS age_code,
        dr."Icd10Code",
        COUNT(*)              AS death_count
    FROM DEATH.DEATH."DEATHRECORDS" dr
    JOIN vehicle_codes vc
      ON dr."Icd10Code" = vc."Code"
    WHERE dr."RaceRecode3" = 1          -- White race
    GROUP BY
        dr."AgeRecode27",
        dr."Icd10Code"
),

/* 6. Average deaths per ICD-10 code within each age group for “vehicle” */
vehicle_avg AS (
    SELECT
        age_code,
        AVG(death_count) AS avg_vehicle_deaths
    FROM vehicle_deaths
    GROUP BY age_code
)

/* 7. Combine results, attach age-group descriptions, and compute difference */
SELECT
    ar."Description"                                            AS "Age_Group",
    ROUND(COALESCE(d.avg_discharge_deaths, 0), 4)               AS "Avg_Discharge_Deaths",
    ROUND(COALESCE(v.avg_vehicle_deaths,   0), 4)               AS "Avg_Vehicle_Deaths",
    ROUND(COALESCE(d.avg_discharge_deaths, 0)
        - COALESCE(v.avg_vehicle_deaths,   0), 4)               AS "Difference_Discharge_minus_Vehicle"
FROM DEATH.DEATH."AGERECODE27" ar
LEFT JOIN discharge_avg d  ON ar."Code" = d.age_code
LEFT JOIN vehicle_avg   v  ON ar."Code" = v.age_code
ORDER BY ar."Code";