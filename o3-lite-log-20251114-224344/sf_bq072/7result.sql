/*  Deaths (ages 12-18) that list at least one ICD-10 code whose description
    contains the word “vehicle” or “firearm”.  
    – Counts are by single year of age (12-18).  
    – “Black” is identified by RaceRecode5 descriptions that contain the word ‘black’. */

WITH
/* 1.  Prepare the list of ages so we can return zero-rows when no deaths found  */
ages AS (
    SELECT column1::NUMBER AS "Age"
    FROM ( VALUES (12),(13),(14),(15),(16),(17),(18) )
),

/* 2.  For every death record, find whether ANY of its Entity-Axis ICD-10 codes
       mention “vehicle” and/or “firearm”.                                  */
eac_flags AS (
    SELECT
        e."DeathRecordId",
        MAX( CASE WHEN icd."Description" ILIKE '%vehicle%' THEN 1 ELSE 0 END )  AS is_vehicle,
        MAX( CASE WHEN icd."Description" ILIKE '%firearm%' THEN 1 ELSE 0 END ) AS is_firearm
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS"  e
    JOIN DEATH.DEATH."ICD10CODE"             icd
          ON icd."Code" = e."Icd10Code"
    GROUP BY e."DeathRecordId"
),

/* 3.  Limit to deaths of persons aged 12-18 years and flag if “Black”.      */
deaths_12_18 AS (
    SELECT
        dr."Id"                                            AS death_id,
        dr."Age"                                           AS age_years,
        CASE 
            WHEN LOWER(rr5."Description") LIKE '%black%'   THEN 1
            ELSE 0
        END                                                AS is_black
    FROM DEATH.DEATH."DEATHRECORDS"        dr
    LEFT JOIN DEATH.DEATH."RACERECODE5"    rr5
           ON dr."RaceRecode5" = rr5."Code"
    WHERE dr."AgeType" = 1                       -- Age reported in years
      AND dr."Age" BETWEEN 12 AND 18             -- ages 12-18 inclusive
)

/* 4.  Combine death info with cause flags, then aggregate.                  */
, death_causes AS (
    SELECT
        d.age_years                           AS age,
        d.is_black,
        f.is_vehicle,
        f.is_firearm
    FROM deaths_12_18 d
    JOIN eac_flags   f
      ON d.death_id = f."DeathRecordId"
)

, aggregated AS (
    SELECT
        age,
        SUM( CASE WHEN is_vehicle = 1                THEN 1 ELSE 0 END )                           AS vehicle_total,
        SUM( CASE WHEN is_vehicle = 1 AND is_black=1 THEN 1 ELSE 0 END )                           AS vehicle_black,
        SUM( CASE WHEN is_firearm = 1                THEN 1 ELSE 0 END )                           AS firearm_total,
        SUM( CASE WHEN is_firearm = 1 AND is_black=1 THEN 1 ELSE 0 END )                           AS firearm_black
    FROM death_causes
    GROUP BY age
)

/* 5.  Return results for every age 12-18, filling in zeros where needed.    */
SELECT
    a."Age",
    COALESCE(ag.vehicle_total , 0) AS "Vehicle_Total_Deaths",
    COALESCE(ag.vehicle_black  , 0) AS "Vehicle_Black_Deaths",
    COALESCE(ag.firearm_total  , 0) AS "Firearm_Total_Deaths",
    COALESCE(ag.firearm_black  , 0) AS "Firearm_Black_Deaths"
FROM ages a
LEFT JOIN aggregated ag
       ON a."Age" = ag.age
ORDER BY a."Age";