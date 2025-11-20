WITH over1hr_metrics AS (   -- MetricIDs that represent a commute of 60 minutes or more
    SELECT 'B08303_011E' AS "MetricID"    -- 60 to 89 minutes
    UNION ALL
    SELECT 'B08303_012E'                  -- 90 or more minutes (if present)
    UNION ALL
    SELECT 'B08303_013E'                  -- any additional 60+-minute category (if present)
),

zip_commuters AS (          -- total 60+ minute commuters for every NY ZIP
    SELECT
        f."ZipCode",
        SUM(f."CensusValueByZip") AS "TotalCommutersOverOneHour"
    FROM "CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE"."PUBLIC"."Fact_CensusValues_ACS2021_ByZip" AS f
    JOIN over1hr_metrics                         AS m  ON f."MetricID" = m."MetricID"
    JOIN "CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE"."PUBLIC"."LU_GeographyExpanded" AS g
         ON f."ZipCode" = g."ZipCode"
    WHERE g."PreferredStateAbbrev" = 'NY'        -- keep only New York ZIP Codes
    GROUP BY f."ZipCode"
),

state_benchmark AS (        -- NY statewide benchmark for 60+ minute commuters
    SELECT
        SUM(sb."StateBenchmarkValue") AS "StateBenchmarkValue",
        MAX(sb."TotalStatePopulation") AS "TotalStatePopulation"
    FROM "CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE"."PUBLIC"."Fact_StateBenchmark_ACS2021" AS sb
    JOIN over1hr_metrics                        AS m ON sb."MetricID" = m."MetricID"
    WHERE sb."StateAbbrev" = 'NY'
)

SELECT
    zc."ZipCode",
    zc."TotalCommutersOverOneHour",
    sb."StateBenchmarkValue",
    sb."TotalStatePopulation"
FROM zip_commuters AS zc
CROSS JOIN state_benchmark AS sb
ORDER BY zc."TotalCommutersOverOneHour" DESC
LIMIT 1;