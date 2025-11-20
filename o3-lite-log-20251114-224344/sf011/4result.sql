WITH bg_population AS (
    /* 1.  Pull 2021 ACS total population for every Block Group in New York (StateAbbrev = 'NY') */
    SELECT  
        f."BlockGroupID",
        CAST(f."CensusValue" AS FLOAT)           AS "BlockGroupPopulation",
        g."StateCountyTractID"
    FROM CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Fact_CensusValues_ACS2021"  AS f
    JOIN CENSUS_GALAXY__ZIP_CODE_TO_BLOCK_GROUP_SAMPLE.PUBLIC."Dim_CensusGeography"        AS g
          ON f."BlockGroupID" = g."BlockGroupID"
    WHERE f."MetricID"   = 'B01003_001E'    -- Total population
      AND g."StateAbbrev" = 'NY'            -- New York State only
),

tract_totals AS (
    /* 2.  Sum Block-Group populations to get the total population for each Tract */
    SELECT
        "StateCountyTractID",
        SUM("BlockGroupPopulation") AS "TotalTractPopulation"
    FROM bg_population
    GROUP BY "StateCountyTractID"
)

/* 3.  Combine Block-Group values with their Tract totals and compute ratio */
SELECT
    bp."BlockGroupID",
    ROUND(bp."BlockGroupPopulation", 4)                 AS "CensusValue",
    bp."StateCountyTractID",
    ROUND(tt."TotalTractPopulation", 4)                 AS "TotalTractPopulation",
    ROUND(bp."BlockGroupPopulation" / NULLIF(tt."TotalTractPopulation",0), 4)
                                                       AS "PopulationRatio"
FROM       bg_population AS bp
INNER JOIN tract_totals   AS tt
        ON bp."StateCountyTractID" = tt."StateCountyTractID"
ORDER BY bp."StateCountyTractID",
         bp."BlockGroupID";