WITH ny_zip_commute AS (
    SELECT 
        f."ZipCode",
        SUM(f."CensusValueByZip") AS "TotalCommutersOverOneHour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip" AS f
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded"          AS g
          ON f."ZipCode" = g."ZipCode"
    WHERE g."PreferredStateAbbrev" = 'NY'
      AND f."MetricID" IN ('B08303_011E',   -- 60-89 minutes
                           'B08303_012E')   -- 90+ minutes
    GROUP BY f."ZipCode"
), max_zip AS (
    SELECT 
        "ZipCode",
        "TotalCommutersOverOneHour"
    FROM ny_zip_commute
    QUALIFY ROW_NUMBER() OVER (ORDER BY "TotalCommutersOverOneHour" DESC) = 1
), state_benchmark AS (
    SELECT 
        SUM("StateBenchmarkValue") AS "StateBenchmarkOverOneHour",
        MAX("TotalStatePopulation") AS "TotalStatePopulation"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021"
    WHERE "StateAbbrev" = 'NY'
      AND "MetricID" IN ('B08303_011E', 'B08303_012E')
)
SELECT 
    m."ZipCode",
    m."TotalCommutersOverOneHour",
    s."StateBenchmarkOverOneHour",
    s."TotalStatePopulation"
FROM max_zip AS m
CROSS JOIN state_benchmark AS s;