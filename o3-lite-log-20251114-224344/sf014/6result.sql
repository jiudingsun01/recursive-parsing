WITH "NY_Zip_OverHour" AS (
    SELECT 
        z."ZipCode",
        SUM(f."CensusValueByZip") AS "TotalCommutersOverOneHour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip" f
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded" z
         ON z."ZipCode" = f."ZipCode"
    WHERE z."PreferredStateAbbrev" = 'NY'
      AND f."MetricID" IN ('B08303_012E', 'B08303_013E')   -- 60-89 minutes & 90+ minutes
    GROUP BY z."ZipCode"
),
"State_Benchmark" AS (
    SELECT
        SUM(s."StateBenchmarkValue") AS "StateBenchmarkOverOneHour",
        MAX(s."TotalStatePopulation") AS "TotalStatePopulation"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021" s
    WHERE s."StateAbbrev" = 'NY'
      AND s."MetricID" IN ('B08303_012E', 'B08303_013E')
)
SELECT 
    n."ZipCode",
    n."TotalCommutersOverOneHour",
    sb."StateBenchmarkOverOneHour",
    sb."TotalStatePopulation"
FROM "NY_Zip_OverHour" n
CROSS JOIN "State_Benchmark" sb
ORDER BY n."TotalCommutersOverOneHour" DESC
LIMIT 1;