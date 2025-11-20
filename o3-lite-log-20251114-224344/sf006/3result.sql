WITH branch_counts AS (
    SELECT
        "STATE_ABBREVIATION",
        /* Active on 2020-03-01 */
        SUM(
            CASE
                WHEN "START_DATE" <= DATE '2020-03-01'
                     AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01')
                THEN 1 ELSE 0
            END
        ) AS "COUNT_2020_03_01",
        /* Active on 2021-12-31 */
        SUM(
            CASE
                WHEN "START_DATE" <= DATE '2021-12-31'
                     AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2021-12-31')
                THEN 1 ELSE 0
            END
        ) AS "COUNT_2021_12_31"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
    WHERE "ID_COUNTRY" = 'country/USA'                -- keep only U.S. branches
      AND "STATE_ABBREVIATION" IS NOT NULL            -- ensure state is present
    GROUP BY "STATE_ABBREVIATION"
)

SELECT
    "STATE_ABBREVIATION",
    "COUNT_2020_03_01"      AS "ACTIVE_BRANCHES_2020_03_01",
    "COUNT_2021_12_31"      AS "ACTIVE_BRANCHES_2021_12_31",
    CASE 
        WHEN "COUNT_2020_03_01" = 0 THEN NULL
        ELSE ROUND(
            ( "COUNT_2021_12_31" - "COUNT_2020_03_01" ) * 100.0 / "COUNT_2020_03_01",
            4
        )
    END                     AS "PERCENT_CHANGE"
FROM branch_counts
ORDER BY "STATE_ABBREVIATION";