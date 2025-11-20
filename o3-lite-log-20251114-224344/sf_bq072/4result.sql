WITH vehicle_firearm_flags AS (
    /* For every death, flag whether any associated ICD-10 code mentions
       “vehicle” or “firearm” in its description (from ICD10CODE table). */
    SELECT
        e."DeathRecordId",
        MAX(CASE WHEN i."Description" ILIKE '%vehicle%' THEN 1 ELSE 0 END)  AS "has_vehicle",
        MAX(CASE WHEN i."Description" ILIKE '%firearm%' THEN 1 ELSE 0 END) AS "has_firearm"
    FROM DEATH.DEATH."ENTITYAXISCONDITIONS" e
    JOIN DEATH.DEATH."ICD10CODE" i
      ON e."Icd10Code" = i."Code"
    GROUP BY e."DeathRecordId"
),
death_info AS (
    /* Keep deaths of persons aged 12-18 years (AgeType = 1 → years) that have either
       a vehicle- or firearm-related ICD-10 code according to the previous CTE. */
    SELECT
        dr."Id"           AS death_id,
        dr."Age"          AS "Age",
        dr."RaceRecode5"  AS "RaceRecode5",
        vf."has_vehicle",
        vf."has_firearm"
    FROM DEATH.DEATH."DEATHRECORDS" dr
    JOIN vehicle_firearm_flags vf
      ON vf."DeathRecordId" = dr."Id"
    WHERE dr."AgeType" = 1
      AND dr."Age" BETWEEN 12 AND 18
      AND (vf."has_vehicle" = 1 OR vf."has_firearm" = 1)
),
death_with_race AS (
    /* Determine if the decedent’s race description contains “black”. */
    SELECT
        di.*,
        CASE
            WHEN LOWER(rc5."Description") LIKE '%black%' THEN 1 ELSE 0
        END AS is_black
    FROM death_info di
    LEFT JOIN DEATH.DEATH."RACERECODE5" rc5
           ON rc5."Code" = di."RaceRecode5"
)
SELECT
    "Age",
    COUNT(DISTINCT CASE WHEN "has_vehicle" = 1 THEN death_id END)      AS "Vehicle_Total_Deaths",
    COUNT(DISTINCT CASE WHEN "has_vehicle" = 1 AND is_black = 1
                        THEN death_id END)                             AS "Vehicle_Black_Deaths",
    COUNT(DISTINCT CASE WHEN "has_firearm" = 1 THEN death_id END)      AS "Firearm_Total_Deaths",
    COUNT(DISTINCT CASE WHEN "has_firearm" = 1 AND is_black = 1
                        THEN death_id END)                             AS "Firearm_Black_Deaths"
FROM death_with_race
GROUP BY "Age"
ORDER BY "Age";