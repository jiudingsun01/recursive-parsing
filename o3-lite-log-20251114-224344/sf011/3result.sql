SELECT
    f."BlockGroupID",
    ROUND(f."CensusValue", 4)                                     AS "BlockGroupPopulation",
    g."StateCountyTractID",
    ROUND(SUM(f."CensusValue") 
          OVER (PARTITION BY g."StateCountyTractID"), 4)          AS "TotalTractPopulation",
    ROUND(
        f."CensusValue" 
        / NULLIF(SUM(f."CensusValue") OVER (PARTITION BY g."StateCountyTractID"), 0)
    , 4)                                                          AS "PopulationRatio"
FROM
    "CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE"."PUBLIC"."Fact_CensusValues_ACS2021" AS f
JOIN
    "CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE"."PUBLIC"."Dim_CensusGeography"      AS g
    ON f."BlockGroupID" = g."BlockGroupID"
WHERE
    f."MetricID"   = 'B01003_001E'   -- Total Population metric
    AND g."StateAbbrev" = 'NY'       -- Limit to New York State
ORDER BY
    g."StateCountyTractID",
    f."BlockGroupID";