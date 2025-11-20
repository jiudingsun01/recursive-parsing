WITH black_codes AS (
    SELECT "Code" AS race_code
    FROM DEATH.DEATH.RACERECODE5
    WHERE LOWER("Description") LIKE '%black%'      -- identify race codes whose description contains 'black'
),

vehicle_firearm_deaths AS (
    /* 1.  Deaths (age 12-18) with at least one ICD-10 condition whose description contains ‘vehicle’ */
    SELECT DISTINCT
           dr."Id"                    AS death_id,
           dr."Age"                   AS age,
           dr."RaceRecode5"           AS race_code,
           'vehicle'                  AS cause_category
    FROM DEATH.DEATH.DEATHRECORDS           dr
    JOIN DEATH.DEATH.ENTITYAXISCONDITIONS   eac  ON eac."DeathRecordId" = dr."Id"
    JOIN DEATH.DEATH.ICD10CODE              icd  ON icd."Code" = eac."Icd10Code"
    WHERE dr."Age" BETWEEN 12 AND 18
      AND LOWER(icd."Description") LIKE '%vehicle%'

    UNION ALL

    /* 2.  Deaths (age 12-18) with at least one ICD-10 condition whose description contains ‘firearm’ */
    SELECT DISTINCT
           dr."Id"                    AS death_id,
           dr."Age"                   AS age,
           dr."RaceRecode5"           AS race_code,
           'firearm'                  AS cause_category
    FROM DEATH.DEATH.DEATHRECORDS           dr
    JOIN DEATH.DEATH.ENTITYAXISCONDITIONS   eac  ON eac."DeathRecordId" = dr."Id"
    JOIN DEATH.DEATH.ICD10CODE              icd  ON icd."Code" = eac."Icd10Code"
    WHERE dr."Age" BETWEEN 12 AND 18
      AND LOWER(icd."Description") LIKE '%firearm%'
)

SELECT
    age,
    cause_category,
    COUNT(*)                                                   AS total_deaths,
    SUM(CASE WHEN race_code IN (SELECT race_code FROM black_codes) THEN 1 ELSE 0 END) AS black_deaths
FROM vehicle_firearm_deaths
GROUP BY
    age,
    cause_category
ORDER BY
    age,
    cause_category;