WITH

/* 1. ICD-10 codes of interest */
"DISCHARGE_CODES" AS (   -- descriptions containing 'discharge' but excluding the 3 unwanted phrases
    SELECT "Code" AS "ICD10Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%discharge%'
      AND LOWER("Description") NOT IN (
            'urethral discharge',
            'discharge of firework',
            'legal intervention involving firearm discharge'
      )
), 

"VEHICLE_CODES" AS (     -- descriptions containing 'vehicle'
    SELECT "Code" AS "ICD10Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%vehicle%'
),

/* 2. White decedents only */
"WHITE_DEATHS" AS (
    SELECT 
        "AgeRecode27"     AS "AGE_CODE",
        "Icd10Code"
    FROM DEATH.DEATH."DEATHRECORDS"
    WHERE "RaceRecode3" = 1          -- 1 = White (per RACERECODE3)
),

/* 3. Death counts per (age group, ICD-10 code) for each category */
"DISCHARGE_COUNTS" AS (
    SELECT 
        WD."AGE_CODE",
        WD."Icd10Code",
        COUNT(*) AS "Death_Count"
    FROM "WHITE_DEATHS"  WD
    JOIN "DISCHARGE_CODES" DC
      ON WD."Icd10Code" = DC."ICD10Code"
    GROUP BY WD."AGE_CODE", WD."Icd10Code"
),

"VEHICLE_COUNTS" AS (
    SELECT 
        WD."AGE_CODE",
        WD."Icd10Code",
        COUNT(*) AS "Death_Count"
    FROM "WHITE_DEATHS"  WD
    JOIN "VEHICLE_CODES" VC
      ON WD."Icd10Code" = VC."ICD10Code"
    GROUP BY WD."AGE_CODE", WD."Icd10Code"
),

/* 4. Average deaths per ICD-10 code within each age group */
"DISCHARGE_AVG" AS (
    SELECT 
        "AGE_CODE",
        AVG("Death_Count") AS "Avg_Deaths_Discharge"
    FROM "DISCHARGE_COUNTS"
    GROUP BY "AGE_CODE"
),

"VEHICLE_AVG" AS (
    SELECT 
        "AGE_CODE",
        AVG("Death_Count") AS "Avg_Deaths_Vehicle"
    FROM "VEHICLE_COUNTS"
    GROUP BY "AGE_CODE"
)

/* 5. Combine, attach age-group labels, and compute difference */
SELECT
    AR27."Description"                            AS "Age_Group",
    COALESCE(D."Avg_Deaths_Discharge", 0)         AS "Avg_Deaths_Discharge",
    COALESCE(V."Avg_Deaths_Vehicle", 0)           AS "Avg_Deaths_Vehicle",
    COALESCE(D."Avg_Deaths_Discharge", 0)
      - COALESCE(V."Avg_Deaths_Vehicle", 0)       AS "Avg_Discharge_vs_Vehicle"
FROM DEATH.DEATH."AGERECODE27" AR27
LEFT JOIN "DISCHARGE_AVG" D
       ON AR27."Code" = D."AGE_CODE"
LEFT JOIN "VEHICLE_AVG"   V
       ON AR27."Code" = V."AGE_CODE"
WHERE D."Avg_Deaths_Discharge" IS NOT NULL 
   OR V."Avg_Deaths_Vehicle" IS NOT NULL
ORDER BY AR27."Code";