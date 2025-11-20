WITH branch_states AS (
    SELECT
        "STATE_ABBREVIATION"                                           AS state,
        /* active on 2020-03-01 */
        CASE
            WHEN "START_DATE"       <= DATE '2020-03-01'
             AND ("END_DATE" IS NULL OR "END_DATE" >= DATE '2020-03-01')
            THEN 1 ELSE 0
        END                                                           AS active_2020,
        /* active on 2021-12-31 */
        CASE
            WHEN "START_DATE"       <= DATE '2021-12-31'
             AND ("END_DATE" IS NULL OR "END_DATE" >= DATE '2021-12-31')
            THEN 1 ELSE 0
        END                                                           AS active_2021
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
    WHERE
        "STATE_ABBREVIATION" IS NOT NULL                  /* keep U.S. states/territories only */
        AND "ID_COUNTRY" = 'country/USA'                  /* limit to U.S. entities            */
        AND "CATEGORY"  = 'Branch'                        /* keep branch-level rows            */
)
/* aggregate to state level and compute percentage change */
SELECT
    state                                                         AS "STATE",
    SUM(active_2020)                                              AS "ACTIVE_BRANCHES_2020_03_01",
    SUM(active_2021)                                              AS "ACTIVE_BRANCHES_2021_12_31",
    /* percentage change, null when 2020 count = 0 */
    CASE
        WHEN SUM(active_2020) = 0 THEN NULL
        ELSE ROUND( (SUM(active_2021) - SUM(active_2020))
                    / SUM(active_2020)::FLOAT * 100 , 4)
    END                                                           AS "PCT_CHANGE_2020_TO_2021"
FROM branch_states
GROUP BY state
ORDER BY state;