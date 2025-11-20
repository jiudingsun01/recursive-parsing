/*-----------------------------------------------------------
For each U.S. state, count the number of financial branch
entities that were active on:
  • 1 March 2020
  • 31 December 2021
Then calculate the percentage change between the two counts.
-----------------------------------------------------------*/
WITH branch_state_activity AS (
    SELECT
        "STATE_ABBREVIATION"                                          AS "STATE",
        "START_DATE"                                                  AS "START_DATE",
        "END_DATE"                                                    AS "END_DATE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
    -- keep only U.S. branches with a valid state code
    WHERE "ID_COUNTRY" = 'country/USA'
      AND "STATE_ABBREVIATION" IS NOT NULL
)

SELECT
    "STATE",

    /* active on 01-Mar-2020 */
    SUM(
        CASE
            WHEN "START_DATE" <= DATE '2020-03-01'
             AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01' )
            THEN 1 ELSE 0
        END
    )                                                                 AS "ACTIVE_2020_03_01",

    /* active on 31-Dec-2021 */
    SUM(
        CASE
            WHEN "START_DATE" <= DATE '2021-12-31'
             AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2021-12-31' )
            THEN 1 ELSE 0
        END
    )                                                                 AS "ACTIVE_2021_12_31",

    /* percentage change, rounded to 4 decimals */
    CASE
        WHEN NULLIF(
                 SUM(
                     CASE
                         WHEN "START_DATE" <= DATE '2020-03-01'
                          AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01' )
                         THEN 1 ELSE 0
                     END
                 ), 0
             ) IS NULL
        THEN NULL
        ELSE ROUND(
                 (
                     SUM(
                         CASE
                             WHEN "START_DATE" <= DATE '2021-12-31'
                              AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2021-12-31' )
                             THEN 1 ELSE 0
                         END
                     )
                     -
                     SUM(
                         CASE
                             WHEN "START_DATE" <= DATE '2020-03-01'
                              AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01' )
                             THEN 1 ELSE 0
                         END
                     )
                 ) * 100.0
                 /
                 NULLIF(
                     SUM(
                         CASE
                             WHEN "START_DATE" <= DATE '2020-03-01'
                              AND ( "END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01' )
                             THEN 1 ELSE 0
                         END
                     ), 0
                 )
             , 4)
    END                                                               AS "PERCENT_CHANGE_2020_03_01_TO_2021_12_31"

FROM branch_state_activity
GROUP BY "STATE"
ORDER BY "STATE";