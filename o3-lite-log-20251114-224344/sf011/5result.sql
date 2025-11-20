WITH "BG_Pop" AS (
    SELECT 
        g."BlockGroupID",
        g."StateCountyTractID",
        cv."CensusValue"                         AS "BlockGroupPopulation"
    FROM CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021"  cv
    JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography"  g
      ON cv."BlockGroupID" = g."BlockGroupID"
    WHERE cv."MetricID"   = 'B01003_001E'   -- Total Population
      AND g."StateAbbrev" = 'NY'            -- New York State only
), 
"Tract_Pop" AS (
    SELECT 
        "StateCountyTractID",
        SUM("BlockGroupPopulation")           AS "TotalTractPopulation"
    FROM "BG_Pop"
    GROUP BY "StateCountyTractID"
)

SELECT 
    bp."BlockGroupID",
    bp."BlockGroupPopulation",
    bp."StateCountyTractID",
    tp."TotalTractPopulation",
    CASE 
        WHEN tp."TotalTractPopulation" = 0 THEN NULL
        ELSE ROUND(bp."BlockGroupPopulation" / tp."TotalTractPopulation", 4)
    END AS "PopulationRatio_BlockGroup_to_Tract"
FROM "BG_Pop"  bp
JOIN "Tract_Pop" tp
  ON bp."StateCountyTractID" = tp."StateCountyTractID"
ORDER BY 
    bp."StateCountyTractID",
    bp."BlockGroupID";