WITH age_groups AS (
    -- list of all age–recode-27 groups so that missing groups get 0 counts
    SELECT "Code" AS age_group
    FROM DEATH.DEATH.AGERECODE27
), 

-- ICD-10 codes whose descriptions contain “discharge” (case-insensitive),
-- excluding the three specified phrases
discharge_icd AS (
    SELECT "Code"
    FROM DEATH.DEATH.ICD10CODE
    WHERE LOWER("Description") LIKE '%discharge%'
      AND LOWER("Description") NOT LIKE '%urethral discharge%'
      AND LOWER("Description") NOT LIKE '%discharge of firework%'
      AND LOWER("Description") NOT LIKE '%legal intervention involving firearm discharge%'
), 

-- ICD-10 codes whose descriptions contain “vehicle” (case-insensitive)
vehicle_icd AS (
    SELECT "Code"
    FROM DEATH.DEATH.ICD10CODE
    WHERE LOWER("Description") LIKE '%vehicle%'
), 

-- death counts for “discharge” ICD-10 codes among White decedents, by age group
discharge_counts AS (
    SELECT 
        dr."AgeRecode27"            AS age_group,
        COUNT(*)                    AS death_count
    FROM DEATH.DEATH.DEATHRECORDS dr
    JOIN discharge_icd di
      ON dr."Icd10Code" = di."Code"
    WHERE dr."RaceRecode3" = 1      -- White
    GROUP BY dr."AgeRecode27"
), 

-- death counts for “vehicle” ICD-10 codes among White decedents, by age group
vehicle_counts AS (
    SELECT 
        dr."AgeRecode27"            AS age_group,
        COUNT(*)                    AS death_count
    FROM DEATH.DEATH.DEATHRECORDS dr
    JOIN vehicle_icd vi
      ON dr."Icd10Code" = vi."Code"
    WHERE dr."RaceRecode3" = 1      -- White
    GROUP BY dr."AgeRecode27"
), 

-- combine counts, filling in zeros where a category had no deaths in an age group
combined AS (
    SELECT
        ag.age_group,
        COALESCE(dc.death_count, 0) AS discharge_deaths,
        COALESCE(vc.death_count, 0) AS vehicle_deaths
    FROM age_groups ag
    LEFT JOIN discharge_counts dc ON ag.age_group = dc.age_group
    LEFT JOIN vehicle_counts  vc ON ag.age_group = vc.age_group
)

-- compute average deaths per age group for each category and their difference
SELECT
    ROUND(AVG(discharge_deaths), 4) AS AVG_DISCHARGE_DEATHS,
    ROUND(AVG(vehicle_deaths),   4) AS AVG_VEHICLE_DEATHS,
    ROUND(AVG(discharge_deaths) - AVG(vehicle_deaths), 4) AS DIFFERENCE_IN_AVG_DEATHS
FROM combined;