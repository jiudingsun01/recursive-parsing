WITH ny_blockgroup_pop AS (
    SELECT
        g."BlockGroupID",
        g."StateCountyTractID",
        CAST(f."CensusValue" AS FLOAT) AS "BlockGroupPopulation"
    FROM CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021" AS f
    JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography" AS g
      ON f."BlockGroupID" = g."BlockGroupID"
    WHERE f."MetricID" = 'B01003_001E'          -- Total population metric
      AND g."StateAbbrev" = 'NY'                -- Restrict to New York State
),
tract_population AS (
    SELECT
        "StateCountyTractID",
        SUM("BlockGroupPopulation") AS "TotalTractPopulation"
    FROM ny_blockgroup_pop
    GROUP BY "StateCountyTractID"
)

SELECT
    nbp."BlockGroupID",
    nbp."BlockGroupPopulation"            AS "CensusValue",
    nbp."StateCountyTractID",
    tp."TotalTractPopulation",
    ROUND(nbp."BlockGroupPopulation" / NULLIF(tp."TotalTractPopulation", 0), 4) 
        AS "PopulationRatioBlockGroupToTract"
FROM ny_blockgroup_pop AS nbp
JOIN tract_population AS tp
  ON nbp."StateCountyTractID" = tp."StateCountyTractID"
ORDER BY
    nbp."StateCountyTractID",
    nbp."BlockGroupID";