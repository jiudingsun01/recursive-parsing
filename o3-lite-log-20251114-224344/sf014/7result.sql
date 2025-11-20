WITH ny_zip_commute AS (
    /* 1.  Gather commuters whose one–way travel time to work is 60 minutes or more
          (ACS table B08303 – lines 011 & 012) for every NY-state ZIP code            */
    SELECT
        fv."ZipCode",
        SUM(fv."CensusValueByZip")          AS commuters_over_one_hour
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021_ByZip"  fv
    JOIN CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."LU_GeographyExpanded"             lu
          ON fv."ZipCode" = lu."ZipCode"
    WHERE lu."PreferredStateAbbrev" = 'NY'
      AND fv."MetricID" IN ('B08303_011E',   -- 60-89 minutes
                            'B08303_012E')   -- 90+ minutes
    GROUP BY fv."ZipCode"
),
state_benchmark AS (
    /* 2.  State-wide benchmark for the same two lines plus total state population   */
    SELECT
        SUM("StateBenchmarkValue") AS state_commuters_over_one_hour,
        MAX("TotalStatePopulation") AS state_population
    FROM CENSUS_GALAXY__AIML_MODEL_DATA_ENRICHMENT_SAMPLE.PUBLIC."Fact_StateBenchmark_ACS2021"
    WHERE "StateAbbrev" = 'NY'
      AND "MetricID" IN ('B08303_011E', 'B08303_012E')
),
max_zip AS (
    /* 3.  Identify the NY ZIP with the most commuters travelling ≥60 minutes        */
    SELECT *
    FROM ny_zip_commute
    ORDER BY commuters_over_one_hour DESC
    LIMIT 1
)
/* 4.  Final answer                                                                 */
SELECT
    mz."ZipCode"                       AS "ZipCode",
    mz.commuters_over_one_hour        AS "TotalCommuters_Over1Hr",
    sb.state_commuters_over_one_hour  AS "StateBenchmark_Over1Hr",
    sb.state_population               AS "TotalStatePopulation"
FROM max_zip mz
CROSS JOIN state_benchmark sb;