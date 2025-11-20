WITH over_hour_metrics AS (   -- Metrics for commute times ≥ 60 minutes
    SELECT "MetricID"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Dim_CensusMetrics"
    WHERE "MetricTableID" = 'B08303'
          AND (
                  LOWER("Descriptor1") LIKE '%60%'          -- “60 to 89 minutes”
               OR LOWER("Descriptor1") LIKE '%90%'          -- “90 or more minutes”
              )
),
zip_over_1hr AS (             -- Sum of ≥ 60-min commuters by NY ZIP
    SELECT
        fz."ZipCode",
        SUM(fz."CensusValueByZip")            AS "TotalCommutersOverOneHour"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip"  fz
    JOIN over_hour_metrics m
          ON fz."MetricID" = m."MetricID"
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded" lu
          ON fz."ZipCode" = lu."ZipCode"
    WHERE lu."PreferredStateAbbrev" = 'NY'
    GROUP BY fz."ZipCode"
),
state_over_1hr AS (           -- New York state benchmark & population for ≥ 60-min commuters
    SELECT
        SUM(fs."StateBenchmarkValue")         AS "StateBenchmarkOverOneHour",
        MAX(fs."TotalStatePopulation")        AS "TotalStatePopulation"
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021" fs
    JOIN over_hour_metrics m
          ON fs."MetricID" = m."MetricID"
    WHERE fs."StateAbbrev" = 'NY'
),
ranked_zips AS (              -- Rank ZIPs by commuters ≥ 60 min
    SELECT
        z.*,
        ROW_NUMBER() OVER (ORDER BY z."TotalCommutersOverOneHour" DESC) AS rn
    FROM zip_over_1hr z
)
SELECT
    r."ZipCode",
    r."TotalCommutersOverOneHour",
    s."StateBenchmarkOverOneHour",
    s."TotalStatePopulation"
FROM ranked_zips r
CROSS JOIN state_over_1hr s
WHERE r.rn = 1;