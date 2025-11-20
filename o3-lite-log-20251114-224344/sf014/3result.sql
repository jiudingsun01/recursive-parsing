WITH ny_commuters AS (
    SELECT 
        f."ZipCode",
        CAST(f."CensusValueByZip" AS FLOAT) AS "TotalCommutersOver1Hour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip"  f
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded" g
          ON f."ZipCode" = g."ZipCode"
    WHERE f."MetricID" = 'B08303_011E'      -- 60 minutes or more commute time
      AND g."PreferredStateAbbrev" = 'NY'   -- restrict to New York State ZIPs
),
state_benchmark AS (
    SELECT 
        "StateBenchmarkValue"      AS "StateBenchmarkOver1Hour",
        "TotalStatePopulation"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021"
    WHERE "StateAbbrev" = 'NY'
      AND "MetricID" = 'B08303_011E'        -- same commute-time metric at state level
)
SELECT 
    nc."ZipCode",
    nc."TotalCommutersOver1Hour",
    sb."StateBenchmarkOver1Hour",
    sb."TotalStatePopulation"
FROM ny_commuters nc
CROSS JOIN state_benchmark sb
ORDER BY nc."TotalCommutersOver1Hour" DESC
LIMIT 1;