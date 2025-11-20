WITH death_level_flags AS (
    /* 1.  Select deaths of persons aged 12-18 years (AgeType = 1 → years)
          2.  Use Entity-Axis conditions to see if ANY ICD-10 code linked to the death
              contains the word “vehicle” or “firearm” in its description
          3.  Keep one row per death with flags for vehicle / firearm involvement
              and the race description                                      */
    SELECT
        dr."Id"                              AS death_id,
        dr."Age"                             AS age_years,
        MAX(CASE WHEN LOWER(icd."Description") LIKE '%vehicle%' THEN 1 ELSE 0 END)  AS has_vehicle,
        MAX(CASE WHEN LOWER(icd."Description") LIKE '%firearm%' THEN 1 ELSE 0 END)  AS has_firearm,
        MAX(r."Description")                 AS race_desc          -- race text for the decedent
    FROM  DEATH.DEATH."DEATHRECORDS"              dr
    JOIN  DEATH.DEATH."ENTITYAXISCONDITIONS"      eac
          ON eac."DeathRecordId" = dr."Id"
    JOIN  DEATH.DEATH."ICD10CODE"                 icd
          ON icd."Code" = eac."Icd10Code"
    LEFT JOIN DEATH.DEATH."RACE"                  r
          ON r."Code" = dr."Race"
    WHERE dr."AgeType" = 1                -- Age expressed in years
      AND dr."Age" BETWEEN 12 AND 18      -- ages 12-18 inclusive
    GROUP BY dr."Id", dr."Age"
)
SELECT
    age_years                                 AS "Age",
    SUM(has_vehicle)                          AS "TOTAL_VEHICLE_DEATHS",
    SUM(CASE WHEN has_vehicle = 1
                 AND LOWER(race_desc) LIKE '%black%' THEN 1 ELSE 0 END)
                                              AS "BLACK_VEHICLE_DEATHS",
    SUM(has_firearm)                          AS "TOTAL_FIREARM_DEATHS",
    SUM(CASE WHEN has_firearm = 1
                 AND LOWER(race_desc) LIKE '%black%' THEN 1 ELSE 0 END)
                                              AS "BLACK_FIREARM_DEATHS"
FROM   death_level_flags
GROUP  BY age_years
ORDER  BY age_years;