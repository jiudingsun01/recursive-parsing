WITH "BG_POP" AS (
    -- 1.  Block-group level population (Total Population = MetricID 'B01003_001E')
    SELECT
        f."BlockGroupID",
        g."StateCountyTractID",
        CAST(f."CensusValue" AS FLOAT)          AS "BlockGroupPopulation"
    FROM
        CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021" AS f
        JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography"  AS g
              ON f."BlockGroupID" = g."BlockGroupID"
    WHERE
        f."MetricID"   = 'B01003_001E'          -- Total population metric
        AND g."StateAbbrev" = 'NY'              -- Limit to New York State
),
"TRACT_POP" AS (
    -- 2.  Aggregate population to the tract level
    SELECT
        "StateCountyTractID",
        SUM("BlockGroupPopulation") AS "TotalTractPopulation"
    FROM
        "BG_POP"
    GROUP BY
        "StateCountyTractID"
)
-- 3.  Combine block-group rows with their tract totals and compute ratios
SELECT
    b."BlockGroupID",
    b."BlockGroupPopulation"      AS "CensusValue",
    b."StateCountyTractID",
    t."TotalTractPopulation",
    ROUND( b."BlockGroupPopulation" / NULLIF(t."TotalTractPopulation",0), 4 ) AS "PopulationRatio"
FROM
    "BG_POP"  AS b
    JOIN "TRACT_POP" AS t
          ON b."StateCountyTractID" = t."StateCountyTractID"
ORDER BY
    b."StateCountyTractID",
    b."BlockGroupID";