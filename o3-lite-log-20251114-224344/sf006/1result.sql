WITH state_branch_counts AS (
    SELECT
        "STATE_ABBREVIATION"                                       AS "STATE",
        SUM(
            CASE 
                WHEN "START_DATE" <= DATE '2020-03-01' 
                     AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01' )
                THEN 1 ELSE 0 
            END
        )                                                          AS "ACTIVE_2020_03_01",
        SUM(
            CASE 
                WHEN "START_DATE" <= DATE '2021-12-31' 
                     AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2021-12-31' )
                THEN 1 ELSE 0 
            END
        )                                                          AS "ACTIVE_2021_12_31"
    FROM
        FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
    WHERE
        "ID_COUNTRY" = 'country/USA'          -- ensure only U.S. branches
        AND "STATE_ABBREVIATION" IS NOT NULL  -- exclude any records lacking a state code
    GROUP BY
        "STATE_ABBREVIATION"
)
SELECT
    "STATE",
    "ACTIVE_2020_03_01",
    "ACTIVE_2021_12_31",
    CASE 
        WHEN "ACTIVE_2020_03_01" = 0 THEN NULL
        ELSE ROUND(
            ( "ACTIVE_2021_12_31" - "ACTIVE_2020_03_01" )
            * 100.0
            / "ACTIVE_2020_03_01"
        , 4)
    END                                                          AS "PCT_CHANGE_PERCENT"
FROM
    state_branch_counts
ORDER BY
    "STATE";