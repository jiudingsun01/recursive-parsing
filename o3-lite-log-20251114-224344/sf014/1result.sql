WITH over1hr_metrics AS (      -- ACS “Travel Time to Work” metrics for 60-89 min and 90+ min
    SELECT 'B08303_012E' AS "MetricID"
    UNION ALL
    SELECT 'B08303_013E'
),
-- 1.  Commuters travelling ≥60 minutes by ZIP (NY only)
zip_commuters AS (
    SELECT  
        f."ZipCode",
        SUM(CAST(f."CensusValueByZip" AS FLOAT)) AS "Total_Commuters_Over1Hour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip"  f
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded"              g
          ON f."ZipCode" = g."ZipCode"
    WHERE g."PreferredStateAbbrev" = 'NY'
      AND f."MetricID" IN (SELECT "MetricID" FROM over1hr_metrics)
    GROUP BY f."ZipCode"
),
-- 2.  State benchmark (NY) for commuters ≥60 minutes & total state population
state_benchmark AS (
    SELECT  
        SUM(fs."StateBenchmarkValue") AS "State_Benchmark_Commuters_Over1Hour",
        MAX(fs."TotalStatePopulation") AS "Total_State_Population"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021" fs
    WHERE fs."StateAbbrev" = 'NY'
      AND fs."MetricID" IN (SELECT "MetricID" FROM over1hr_metrics)
)
-- 3.  ZIP with the highest number of ≥60-minute commuters
SELECT  
    zc."ZipCode",
    ROUND(zc."Total_Commuters_Over1Hour", 4)      AS "Total_Commuters_Over1Hour",
    ROUND(sb."State_Benchmark_Commuters_Over1Hour", 4) AS "State_Benchmark_Commuters_Over1Hour",
    sb."Total_State_Population"
FROM (
    SELECT * 
    FROM zip_commuters 
    ORDER BY "Total_Commuters_Over1Hour" DESC 
    LIMIT 1
) zc
CROSS JOIN state_benchmark sb;