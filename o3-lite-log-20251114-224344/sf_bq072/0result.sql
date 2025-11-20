WITH

/* 1.  Deaths (12-18 yrs, age reported in years) that have at least one ICD-10
         code whose DESCRIPTION contains the word “vehicle”               */
vehicle_deaths AS (
    SELECT DISTINCT
           dr."Id"      AS death_id,
           dr."Age"     AS age,
           rc."Description" AS race_desc
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS"  eac
    JOIN DEATH.DEATH."ICD10CODE"              icd
          ON eac."Icd10Code" = icd."Code"
    JOIN DEATH.DEATH."DEATHRECORDS"           dr
          ON dr."Id" = eac."DeathRecordId"
    LEFT JOIN DEATH.DEATH."RACE"              rc
          ON dr."Race" = rc."Code"
    WHERE dr."AgeType" = 1                       -- age reported in years
      AND dr."Age" BETWEEN 12 AND 18             -- ages 12-18 inclusive
      AND LOWER(icd."Description") LIKE '%vehicle%'
),

/* 2. Aggregate vehicle-related deaths */
vehicle_agg AS (
    SELECT
        age,
        COUNT(death_id)                                            AS vehicle_total_deaths,
        SUM(CASE WHEN LOWER(race_desc) LIKE '%black%' THEN 1 ELSE 0 END)
                                                                   AS vehicle_black_deaths
    FROM vehicle_deaths
    GROUP BY age
),

/* 3.  Deaths (12-18 yrs, age in years) that have at least one ICD-10
         code whose DESCRIPTION contains the word “firearm”          */
firearm_deaths AS (
    SELECT DISTINCT
           dr."Id"      AS death_id,
           dr."Age"     AS age,
           rc."Description" AS race_desc
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS"  eac
    JOIN DEATH.DEATH."ICD10CODE"              icd
          ON eac."Icd10Code" = icd."Code"
    JOIN DEATH.DEATH."DEATHRECORDS"           dr
          ON dr."Id" = eac."DeathRecordId"
    LEFT JOIN DEATH.DEATH."RACE"              rc
          ON dr."Race" = rc."Code"
    WHERE dr."AgeType" = 1                       -- age reported in years
      AND dr."Age" BETWEEN 12 AND 18             -- ages 12-18 inclusive
      AND LOWER(icd."Description") LIKE '%firearm%'
),

/* 4. Aggregate firearm-related deaths */
firearm_agg AS (
    SELECT
        age,
        COUNT(death_id)                                            AS firearm_total_deaths,
        SUM(CASE WHEN LOWER(race_desc) LIKE '%black%' THEN 1 ELSE 0 END)
                                                                   AS firearm_black_deaths
    FROM firearm_deaths
    GROUP BY age
),

/* 5. Generate the list of ages 12-18 to ensure every age appears */
ages AS (
    SELECT column1::NUMBER AS age
    FROM (VALUES (12),(13),(14),(15),(16),(17),(18))
)

/* 6. Combine results */
SELECT
    a.age,
    COALESCE(v.vehicle_total_deaths , 0) AS vehicle_total_deaths,
    COALESCE(v.vehicle_black_deaths , 0) AS vehicle_black_deaths,
    COALESCE(f.firearm_total_deaths , 0) AS firearm_total_deaths,
    COALESCE(f.firearm_black_deaths , 0) AS firearm_black_deaths
FROM        ages a
LEFT  JOIN  vehicle_agg v  ON a.age = v.age
LEFT  JOIN  firearm_agg f  ON a.age = f.age
ORDER BY     a.age;