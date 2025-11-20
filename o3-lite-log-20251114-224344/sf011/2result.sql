WITH bg_population_ny AS (
    /* 1. Block-group level population for New York State (ACS 2021, total population) */
    SELECT 
        f."BlockGroupID",
        CAST(f."CensusValue" AS FLOAT)                    AS "BlockGroupPopulation",
        g."StateCountyTractID"
    FROM CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021"  f
    JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography"        g
          ON f."BlockGroupID" = g."BlockGroupID"
    WHERE f."MetricID" = 'B01003_001E'       -- Total population metric
      AND g."StateAbbrev" = 'NY'             -- New York State only
),

tract_population AS (
    /* 2. Total population per tract (sum of its block groups) */
    SELECT
        "StateCountyTractID",
        SUM("BlockGroupPopulation") AS "TotalTractPopulation"
    FROM bg_population_ny
    GROUP BY "StateCountyTractID"
)

/* 3. Final result: population distribution of each block group within its tract */
SELECT
    b."BlockGroupID",
    b."BlockGroupPopulation"                       AS "CensusValue",
    b."StateCountyTractID",
    t."TotalTractPopulation",
    ROUND(
        b."BlockGroupPopulation" / NULLIF(t."TotalTractPopulation", 0)
    , 4)                                           AS "BlockGroupPopulationRatio"
FROM bg_population_ny b
JOIN tract_population t
      ON b."StateCountyTractID" = t."StateCountyTractID"
ORDER BY b."StateCountyTractID", b."BlockGroupID";