WITH long_commute_metrics AS (   -- Metric IDs that represent commuting 60 minutes or longer
    SELECT DISTINCT "MetricID"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Dim_CensusMetrics"
    WHERE "MetricTableID" = 'B08303'
      AND (
              UPPER("Descriptor1") LIKE '%60%'      -- e.g., "60 minutes or more", "60-89 minutes"
           OR UPPER("Descriptor1") LIKE '%90%'      -- e.g., "90 minutes or more"
          )
), ny_zip_long_commute AS (       -- Sum long-commute counts for every NY ZIP code
    SELECT f."ZipCode",
           SUM(f."CensusValueByZip") AS "TotalCommutersOverOneHour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip"       f
    JOIN long_commute_metrics                                                                          m
      ON f."MetricID" = m."MetricID"
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded"                z
      ON f."ZipCode" = z."ZipCode"
    WHERE z."PreferredStateAbbrev" = 'NY'
    GROUP BY f."ZipCode"
), top_zip AS (                  -- ZIP with the highest long-commute count
    SELECT "ZipCode", "TotalCommutersOverOneHour"
    FROM ny_zip_long_commute
    ORDER BY "TotalCommutersOverOneHour" DESC
    LIMIT 1
), ny_state_benchmark AS (       -- NY statewide benchmark for the same metrics
    SELECT SUM("StateBenchmarkValue")       AS "StateBenchmarkOverOneHour",
           MAX("TotalStatePopulation")      AS "TotalStatePopulation"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021"          sb
    JOIN long_commute_metrics                                                                          m
      ON sb."MetricID" = m."MetricID"
    WHERE sb."StateAbbrev" = 'NY'
)
SELECT 
    t."ZipCode",
    t."TotalCommutersOverOneHour",
    s."StateBenchmarkOverOneHour",
    s."TotalStatePopulation"
FROM top_zip t
CROSS JOIN ny_state_benchmark s;