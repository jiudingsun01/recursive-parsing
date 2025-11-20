WITH
/* 1.  ICD-10 codes that belong to the two text-based groups                      */
"DISCHARGE_ICD" AS (          /* contains “discharge” but excludes three phrases */
    SELECT "Code"
    FROM   DEATH.DEATH.ICD10CODE
    WHERE  LOWER("Description") LIKE '%discharge%'
      AND  LOWER("Description") NOT LIKE 'urethral discharge%'
      AND  LOWER("Description") NOT LIKE '%discharge of firework%'
      AND  LOWER("Description") NOT LIKE '%legal intervention involving firearm discharge%'
),
"VEHICLE_ICD" AS (            /* contains the word “vehicle”                     */
    SELECT "Code"
    FROM   DEATH.DEATH.ICD10CODE
    WHERE  LOWER("Description") LIKE '%vehicle%'
),

/* 2.  Deaths of White decedents only                                             */
"WHITE_DEATHS" AS (
    SELECT
        DR."AgeRecode27"  AS "AGE_CODE",
        DR."Icd10Code"    AS "ICD_CODE"
    FROM  DEATH.DEATH.DEATHRECORDS DR
    WHERE DR."RaceRecode3" = 1                        -- 1 = White
),

/* 3.  Count deaths per (age group , ICD code) for each text group               */
"DISCHARGE_COUNTS" AS (
    SELECT
        WD."AGE_CODE",
        WD."ICD_CODE",
        COUNT(*)  AS "DEATH_CNT"
    FROM   WHITE_DEATHS WD
    JOIN   DISCHARGE_ICD DI
           ON WD."ICD_CODE" = DI."Code"
    GROUP BY WD."AGE_CODE", WD."ICD_CODE"
),
"VEHICLE_COUNTS" AS (
    SELECT
        WD."AGE_CODE",
        WD."ICD_CODE",
        COUNT(*)  AS "DEATH_CNT"
    FROM   WHITE_DEATHS WD
    JOIN   VEHICLE_ICD VI
           ON WD."ICD_CODE" = VI."Code"
    GROUP BY WD."AGE_CODE", WD."ICD_CODE"
),

/* 4.  Average number of deaths (mean of ICD-specific counts) within each
       age group for the two categories                                           */
"DISCHARGE_AVG" AS (
    SELECT
        "AGE_CODE",
        AVG("DEATH_CNT") AS "AVG_DEATHS_DISCHARGE"
    FROM   DISCHARGE_COUNTS
    GROUP BY "AGE_CODE"
),
"VEHICLE_AVG" AS (
    SELECT
        "AGE_CODE",
        AVG("DEATH_CNT") AS "AVG_DEATHS_VEHICLE"
    FROM   VEHICLE_COUNTS
    GROUP BY "AGE_CODE"
)

/* 5.  Combine the two averages and compute the difference                        */
SELECT
    AR27."Description"                    AS "AGE_GROUP",
    DA."AVG_DEATHS_DISCHARGE",
    VA."AVG_DEATHS_VEHICLE",
    DA."AVG_DEATHS_DISCHARGE" - VA."AVG_DEATHS_VEHICLE"  AS "DIFFERENCE"
FROM       DEATH.DEATH.AGERECODE27 AR27
LEFT JOIN  DISCHARGE_AVG DA ON AR27."Code" = DA."AGE_CODE"
LEFT JOIN  VEHICLE_AVG   VA ON AR27."Code" = VA."AGE_CODE"
WHERE      DA."AGE_CODE" IS NOT NULL   -- keep only age groups present in data
ORDER BY   AR27."Code";