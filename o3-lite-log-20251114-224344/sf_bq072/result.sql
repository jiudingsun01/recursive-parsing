WITH
/* 1.  ICD-10 codes whose text mentions “vehicle” */
icd_vehicle AS (  
    SELECT "Code" AS "Icd10Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%vehicle%'
),

/* 2.  ICD-10 codes whose text mentions “firearm” */
icd_firearm AS (  
    SELECT "Code" AS "Icd10Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%firearm%'
),

/* 3.  Death records that list at least one “vehicle” ICD-10 code */
vehicle_deaths AS (  
    SELECT DISTINCT "DeathRecordId"
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS"
    WHERE "Icd10Code" IN (SELECT "Icd10Code" FROM icd_vehicle)
),

/* 4.  Death records that list at least one “firearm” ICD-10 code */
firearm_deaths AS (  
    SELECT DISTINCT "DeathRecordId"
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS"
    WHERE "Icd10Code" IN (SELECT "Icd10Code" FROM icd_firearm)
),

/* 5.  Codes whose race description contains “black” */
black_codes AS (  
    SELECT "Code" AS "RaceRecode5"
    FROM DEATH.DEATH."RACERECODE5"
    WHERE LOWER("Description") LIKE '%black%'
),

/* 6.  Relevant death records for ages 12-18 (in years)               */
base AS (  
    SELECT
        dr."Id"                       AS "DeathRecordId",
        dr."Age",
        dr."RaceRecode5",
        CASE WHEN vd."DeathRecordId" IS NOT NULL THEN 1 ELSE 0 END AS vehicle_flag,
        CASE WHEN fd."DeathRecordId" IS NOT NULL THEN 1 ELSE 0 END AS firearm_flag
    FROM DEATH.DEATH."DEATHRECORDS" dr
    LEFT JOIN vehicle_deaths vd   ON dr."Id" = vd."DeathRecordId"
    LEFT JOIN firearm_deaths fd   ON dr."Id" = fd."DeathRecordId"
    WHERE dr."AgeType" = 1              -- age expressed in years
      AND dr."Age" BETWEEN 12 AND 18
)

/* 7.  Final aggregation                                               */
SELECT
    b."Age"                                                    AS "Age",
    SUM(b.vehicle_flag)                                        AS "vehicle_total_deaths",
    SUM(CASE WHEN b.vehicle_flag = 1
              AND bc."RaceRecode5" IS NOT NULL THEN 1 ELSE 0 END) AS "vehicle_black_deaths",
    SUM(b.firearm_flag)                                        AS "firearm_total_deaths",
    SUM(CASE WHEN b.firearm_flag = 1
              AND bc."RaceRecode5" IS NOT NULL THEN 1 ELSE 0 END) AS "firearm_black_deaths"
FROM base b
LEFT JOIN black_codes bc
       ON b."RaceRecode5" = bc."RaceRecode5"
GROUP BY b."Age"
ORDER BY b."Age";