WITH

/* 1.  ICD-10 code sets                                               */
discharge_codes AS (          -- descriptions containing “discharge” but excluding 3 specific phrases
    SELECT  "Code"
    FROM    DEATH.DEATH.ICD10CODE
    WHERE   LOWER("Description") LIKE '%discharge%'
      AND   LOWER("Description") NOT IN (
                'urethral discharge',
                'discharge of firework',
                'legal intervention involving firearm discharge'
            )
),
vehicle_codes AS (            -- descriptions containing “vehicle”
    SELECT  "Code"
    FROM    DEATH.DEATH.ICD10CODE
    WHERE   LOWER("Description") LIKE '%vehicle%'
),

/* 2.  Deaths of White decedents (RaceRecode3 = 1)                    */
white_deaths AS (
    SELECT  "AgeRecode27",
            "Icd10Code"
    FROM    DEATH.DEATH.DEATHRECORDS
    WHERE   "RaceRecode3" = 1
),

/* 3.  Death counts per age-group & ICD-10 code for each set          */
discharge_counts AS (
    SELECT  wd."AgeRecode27",
            wd."Icd10Code",
            COUNT(*)            AS death_cnt
    FROM    white_deaths  wd
    JOIN    discharge_codes dc
           ON wd."Icd10Code" = dc."Code"
    GROUP BY wd."AgeRecode27",
             wd."Icd10Code"
),
vehicle_counts AS (
    SELECT  wd."AgeRecode27",
            wd."Icd10Code",
            COUNT(*)            AS death_cnt
    FROM    white_deaths  wd
    JOIN    vehicle_codes vc
           ON wd."Icd10Code" = vc."Code"
    GROUP BY wd."AgeRecode27",
             wd."Icd10Code"
),

/* 4.  Average deaths per age-group for each code set                 */
discharge_avg AS (
    SELECT  "AgeRecode27",
            AVG(death_cnt)      AS avg_discharge_deaths
    FROM    discharge_counts
    GROUP BY "AgeRecode27"
),
vehicle_avg AS (
    SELECT  "AgeRecode27",
            AVG(death_cnt)      AS avg_vehicle_deaths
    FROM    vehicle_counts
    GROUP BY "AgeRecode27"
)

/* 5.  Combine, label age groups, and compute difference              */
SELECT  ar27."Description"                                         AS "Age_Group",
        COALESCE(d.avg_discharge_deaths, 0)                        AS "Avg_Deaths_Discharge",
        COALESCE(v.avg_vehicle_deaths, 0)                          AS "Avg_Deaths_Vehicle",
        COALESCE(d.avg_discharge_deaths, 0) 
        - COALESCE(v.avg_vehicle_deaths, 0)                        AS "Difference_Discharge_minus_Vehicle"
FROM    DEATH.DEATH.AGERECODE27                ar27
LEFT JOIN discharge_avg                         d ON ar27."Code" = d."AgeRecode27"
LEFT JOIN vehicle_avg                           v ON ar27."Code" = v."AgeRecode27"
WHERE   d.avg_discharge_deaths IS NOT NULL      -- keep age groups that have at least one of the metrics
     OR v.avg_vehicle_deaths  IS NOT NULL
ORDER BY ar27."Code";