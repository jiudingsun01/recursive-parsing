/* ----------------------------------------------------------
   Active U.S. financial branch entities on
   1) 2020-03-01 and 2) 2021-12-31, plus % change by state
   ---------------------------------------------------------- */
WITH branch_entities AS (   -- restrict to U.S. branches & keep only the fields we need
    SELECT
        "ID_STATE",
        "START_DATE",
        "END_DATE"
    FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
    WHERE "ID_COUNTRY" = 'country/USA'
),

/* ---------- count of entities active on 01-Mar-2020 ---------- */
active_2020 AS (
    SELECT
        "ID_STATE",
        COUNT(*)      AS cnt_2020
    FROM branch_entities
    WHERE "START_DATE" <= '2020-03-01'
      AND ( "END_DATE" IS NULL OR "END_DATE" >= '2020-03-01' )
    GROUP BY "ID_STATE"
),

/* ---------- count of entities active on 31-Dec-2021 ---------- */
active_2021 AS (
    SELECT
        "ID_STATE",
        COUNT(*)      AS cnt_2021
    FROM branch_entities
    WHERE "START_DATE" <= '2021-12-31'
      AND ( "END_DATE" IS NULL OR "END_DATE" >= '2021-12-31' )
    GROUP BY "ID_STATE"
),

/* ---------- combine the two counts, making sure to keep all states ---------- */
combined AS (
    SELECT
        COALESCE(a."ID_STATE", b."ID_STATE")            AS "ID_STATE",
        COALESCE(a.cnt_2020, 0)                         AS cnt_2020,
        COALESCE(b.cnt_2021, 0)                         AS cnt_2021
    FROM active_2020 a
    FULL OUTER JOIN active_2021 b
        ON a."ID_STATE" = b."ID_STATE"
),

/* ---------- add state names from the geography index ---------- */
with_names AS (
    SELECT
        c."ID_STATE",
        g."GEO_NAME"                                    AS state_name,
        c.cnt_2020,
        c.cnt_2021,
        CASE 
            WHEN c.cnt_2020 = 0 THEN NULL                      -- avoid divide-by-zero
            ELSE ROUND( (c.cnt_2021 - c.cnt_2020) * 100.0 / c.cnt_2020, 4)
        END                                             AS percent_change
    FROM combined c
    LEFT JOIN FINANCE__ECONOMICS.CYBERSYN.GEOGRAPHY_INDEX g
           ON g."GEO_ID" = c."ID_STATE"
)

SELECT
    state_name                                          AS "STATE_NAME",
    "ID_STATE"                                          AS "STATE_GEO_ID",
    cnt_2020                                            AS "ACTIVE_ENTITIES_2020_03_01",
    cnt_2021                                            AS "ACTIVE_ENTITIES_2021_12_31",
    percent_change                                      AS "PERCENT_CHANGE"
FROM with_names
ORDER BY state_name;