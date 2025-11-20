SELECT
    f."STATE_ABBREVIATION"                                       AS "STATE_ABBREVIATION",
    g."GEO_NAME"                                                 AS "STATE_NAME",
    
    /* Active branches on 01-Mar-2020 */
    SUM(
        CASE 
            WHEN f."START_DATE" <= DATE '2020-03-01'
             AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2020-03-01')
            THEN 1 ELSE 0 
        END
    )                                                            AS "ACTIVE_BRANCHES_2020_03_01",
    
    /* Active branches on 31-Dec-2021 */
    SUM(
        CASE 
            WHEN f."START_DATE" <= DATE '2021-12-31'
             AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2021-12-31')
            THEN 1 ELSE 0 
        END
    )                                                            AS "ACTIVE_BRANCHES_2021_12_31",
    
    /* Percentage change between the two dates */
    CASE
        WHEN SUM(
                 CASE 
                     WHEN f."START_DATE" <= DATE '2020-03-01'
                      AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2020-03-01')
                     THEN 1 ELSE 0 
                 END
             ) = 0
        THEN NULL
        ELSE
            (
                SUM(
                    CASE 
                        WHEN f."START_DATE" <= DATE '2021-12-31'
                         AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2021-12-31')
                        THEN 1 ELSE 0 
                    END
                )
              - SUM(
                    CASE 
                        WHEN f."START_DATE" <= DATE '2020-03-01'
                         AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2020-03-01')
                        THEN 1 ELSE 0 
                    END
                )
            )
            * 100.0
            / NULLIF(
                  SUM(
                      CASE 
                          WHEN f."START_DATE" <= DATE '2020-03-01'
                           AND (f."END_DATE" IS NULL OR f."END_DATE" >= DATE '2020-03-01')
                          THEN 1 ELSE 0 
                      END
                  ), 0
              )
    END                                                         AS "PERCENT_CHANGE"
FROM
    "FINANCE__ECONOMICS"."CYBERSYN"."FINANCIAL_BRANCH_ENTITIES" f
    LEFT JOIN "FINANCE__ECONOMICS"."CYBERSYN"."GEOGRAPHY_INDEX" g
           ON f."ID_STATE" = g."GEO_ID"
WHERE
    f."ID_COUNTRY" = 'country/USA'              -- ensure U.S. branches only
    AND f."STATE_ABBREVIATION" IS NOT NULL      -- exclude unknown states
GROUP BY
    f."STATE_ABBREVIATION",
    g."GEO_NAME"
ORDER BY
    f."STATE_ABBREVIATION";