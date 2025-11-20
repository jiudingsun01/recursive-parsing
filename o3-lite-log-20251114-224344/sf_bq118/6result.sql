WITH
/* 1.  ICD-10 codes whose descriptions contain “discharge” (minus the three exclusions) */
discharge_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH.ICD10CODE
    WHERE LOWER("Description") LIKE '%discharge%'
      AND LOWER("Description") NOT IN (
          'urethral discharge',
          'discharge of firework',
          'legal intervention involving firearm discharge'
      )
),
/* 2.  ICD-10 codes whose descriptions contain “vehicle” */
vehicle_codes AS (
    SELECT "Code"
    FROM DEATH.DEATH.ICD10CODE
    WHERE LOWER("Description") LIKE '%vehicle%'
),
/* 3.  Count deaths for White (RaceRecode3 = 1) by age-group (AgeRecode27) and category */
death_counts AS (
    SELECT
        dr."AgeRecode27"                         AS age_group,
        'discharge'                              AS category,
        COUNT(*)                                 AS deaths
    FROM DEATH.DEATH.DEATHRECORDS dr
    JOIN discharge_codes dc
      ON dr."Icd10Code" = dc."Code"
    WHERE dr."RaceRecode3" = 1
    GROUP BY dr."AgeRecode27"

    UNION ALL

    SELECT
        dr."AgeRecode27"                         AS age_group,
        'vehicle'                                AS category,
        COUNT(*)                                 AS deaths
    FROM DEATH.DEATH.DEATHRECORDS dr
    JOIN vehicle_codes vc
      ON dr."Icd10Code" = vc."Code"
    WHERE dr."RaceRecode3" = 1
    GROUP BY dr."AgeRecode27"
),
/* 4.  Average deaths per age group for each category */
avg_deaths AS (
    SELECT
        category,
        AVG(deaths) AS avg_deaths_per_age_group
    FROM death_counts
    GROUP BY category
)
/* 5.  Difference in averages (Discharge – Vehicle) */
SELECT
    discharge.avg_deaths_per_age_group AS discharge_avg_deaths,
    vehicle.avg_deaths_per_age_group   AS vehicle_avg_deaths,
    discharge.avg_deaths_per_age_group 
        - vehicle.avg_deaths_per_age_group      AS difference
FROM (SELECT * FROM avg_deaths WHERE category = 'discharge')  discharge,
     (SELECT * FROM avg_deaths WHERE category = 'vehicle')    vehicle;