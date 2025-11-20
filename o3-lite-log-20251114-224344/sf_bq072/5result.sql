/*  For every single‐year age 12‒18, count:
      1. All deaths that had at least one ICD-10 condition whose description contains the word ‘vehicle’.
      2. Of those, how many were decedents whose race description contains the word ‘black’.
      3. The same pair of counts for ICD-10 descriptions that contain the word ‘firearm’.
    Notes
      • ENTITYAXISCONDITIONS links each death record (DeathRecordId) to all ICD-10 codes involved.
      • ICD-10 descriptions are taken from DEATH.DEATH.ICD10CODE.
      • “Black” race is identified by DEATH.DEATH.RACE records whose Description ILIKE '%black%'.
      • Ages are restricted to 12–18 (inclusive) and to AgeType = 1 (years).
*/

WITH vehicle_firearm_deaths AS (
    /* One row per death-record / category (vehicle or firearm) */
    SELECT DISTINCT
           ea."DeathRecordId",
           CASE
               WHEN ic."Description" ILIKE '%vehicle%'  THEN 'vehicle'
               WHEN ic."Description" ILIKE '%firearm%' THEN 'firearm'
           END AS category
    FROM   DEATH.DEATH.ENTITYAXISCONDITIONS  ea
    JOIN   DEATH.DEATH.ICD10CODE             ic  ON ic."Code" = ea."Icd10Code"
    WHERE  ic."Description" ILIKE '%vehicle%'
        OR ic."Description" ILIKE '%firearm%'
)
SELECT
       dr."Age"                                   AS "Age",
       /* vehicle deaths */
       COUNT(DISTINCT CASE WHEN vfd.category = 'vehicle' THEN dr."Id" END)                             AS "Vehicle_Total_Deaths",
       COUNT(DISTINCT CASE WHEN vfd.category = 'vehicle' AND r."Description" ILIKE '%black%' THEN dr."Id" END)
                                                     AS "Vehicle_Black_Deaths",
       /* firearm deaths */
       COUNT(DISTINCT CASE WHEN vfd.category = 'firearm' THEN dr."Id" END)                              AS "Firearm_Total_Deaths",
       COUNT(DISTINCT CASE WHEN vfd.category = 'firearm' AND r."Description" ILIKE '%black%' THEN dr."Id" END)
                                                     AS "Firearm_Black_Deaths"
FROM   DEATH.DEATH.DEATHRECORDS        dr
JOIN   vehicle_firearm_deaths          vfd ON vfd."DeathRecordId" = dr."Id"
LEFT JOIN DEATH.DEATH.RACE             r   ON r."Code" = dr."Race"
WHERE  dr."AgeType" = 1                      -- Age recorded in years
  AND  dr."Age" BETWEEN 12 AND 18            -- ages 12 through 18 inclusive
GROUP BY
       dr."Age"
ORDER BY
       dr."Age";