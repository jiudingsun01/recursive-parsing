WITH ny_blockgroup_pop AS (
    /* 1.  Pull 2021 ACS total-population values for every NY block group */
    SELECT
        f."BlockGroupID",
        CAST(f."CensusValue" AS FLOAT)               AS "BlockGroupPopulation",
        g."StateCountyTractID"
    FROM
        CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021"  f
        JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography"   g
              ON f."BlockGroupID" = g."BlockGroupID"
    WHERE
        f."MetricID"  = 'B01003_001E'   -- Total population metric
        AND g."StateFIPS" = '36'        -- New York State
)

SELECT
    "BlockGroupID",
    "BlockGroupPopulation"                                AS "CensusValue",
    "StateCountyTractID",
    /* 2.  Total tract population (sum of member block groups) */
    SUM("BlockGroupPopulation") 
        OVER (PARTITION BY "StateCountyTractID")          AS "TractPopulation",
    /* 3.  Ratio of block-group population to its tract’s population */
    ROUND(
        "BlockGroupPopulation" 
        / NULLIF(SUM("BlockGroupPopulation") 
                 OVER (PARTITION BY "StateCountyTractID"), 0)
        , 4)                                              AS "PopulationRatio_BlockGroupToTract"
FROM ny_blockgroup_pop
ORDER BY "StateCountyTractID", "BlockGroupID";