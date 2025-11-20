WITH
/* list of ages 12–18 so every age appears in the final output */
ages AS (
    SELECT (12 + SEQ4()) :: NUMBER AS "Age"
    FROM TABLE(GENERATOR(ROWCOUNT => 7))       -- returns 0-6  ==> 12-18
),

/* ICD-10 codes whose descriptions contain the word “vehicle” */
vehicle_icd AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%vehicle%'
),

/* ICD-10 codes whose descriptions contain the word “firearm” */
firearm_icd AS (
    SELECT "Code"
    FROM DEATH.DEATH."ICD10CODE"
    WHERE LOWER("Description") LIKE '%firearm%'
),

/* distinct death records that involve at least one “vehicle” ICD-10 code */
vehicle_deaths AS (
    SELECT DISTINCT
           dr."Id"            AS "DeathRecordId",
           dr."Age"           AS "Age",
           dr."RaceRecode5"   AS "RaceRecode5"
    FROM DEATH.DEATH."DEATHRECORDS"           dr
    JOIN DEATH.DEATH."ENTITYAXISCONDITIONS"   eac
         ON eac."DeathRecordId" = dr."Id"
    JOIN vehicle_icd                          vicd
         ON vicd."Code" = eac."Icd10Code"
    /* restrict to ages 12-18 expressed in years               */
    WHERE dr."AgeType" = 1                    -- 1 = years (other values are months, days, etc.)
      AND dr."Age" BETWEEN 12 AND 18
),

/* distinct death records that involve at least one “firearm” ICD-10 code */
firearm_deaths AS (
    SELECT DISTINCT
           dr."Id"            AS "DeathRecordId",
           dr."Age"           AS "Age",
           dr."RaceRecode5"   AS "RaceRecode5"
    FROM DEATH.DEATH."DEATHRECORDS"           dr
    JOIN DEATH.DEATH."ENTITYAXISCONDITIONS"   eac
         ON eac."DeathRecordId" = dr."Id"
    JOIN firearm_icd                          ficd
         ON ficd."Code" = eac."Icd10Code"
    WHERE dr."AgeType" = 1
      AND dr."Age" BETWEEN 12 AND 18
),

/* add race description so we can test for “black” */
vehicle_agg AS (
    SELECT
        vd."Age",
        COUNT(*)                                                    AS "Vehicle_Total_Deaths",
        SUM(CASE WHEN LOWER(r5."Description") LIKE '%black%' THEN 1 ELSE 0 END)
                                                                    AS "Vehicle_Black_Deaths"
    FROM vehicle_deaths                    vd
    LEFT JOIN DEATH.DEATH."RACERECODE5"    r5
           ON r5."Code" = vd."RaceRecode5"
    GROUP BY vd."Age"
),

firearm_agg AS (
    SELECT
        fd."Age",
        COUNT(*)                                                    AS "Firearm_Total_Deaths",
        SUM(CASE WHEN LOWER(r5."Description") LIKE '%black%' THEN 1 ELSE 0 END)
                                                                    AS "Firearm_Black_Deaths"
    FROM firearm_deaths                   fd
    LEFT JOIN DEATH.DEATH."RACERECODE5"   r5
           ON r5."Code" = fd."RaceRecode5"
    GROUP BY fd."Age"
)

/* final result: one row per age 12-18 with both vehicle & firearm counts */
SELECT
    a."Age",
    COALESCE(v."Vehicle_Total_Deaths", 0)  AS "Vehicle_Total_Deaths",
    COALESCE(v."Vehicle_Black_Deaths", 0)  AS "Vehicle_Black_Deaths",
    COALESCE(f."Firearm_Total_Deaths", 0)  AS "Firearm_Total_Deaths",
    COALESCE(f."Firearm_Black_Deaths", 0)  AS "Firearm_Black_Deaths"
FROM ages                           a
LEFT JOIN vehicle_agg               v ON a."Age" = v."Age"
LEFT JOIN firearm_agg               f ON a."Age" = f."Age"
ORDER BY a."Age";