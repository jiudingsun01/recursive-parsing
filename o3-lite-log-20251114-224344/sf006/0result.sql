WITH
    -- Keep only U.S. branch-level rows and the columns we need
    branch_entities AS (
        SELECT
            "ID_RSSD",
            "STATE_ABBREVIATION",
            "START_DATE",
            "END_DATE"
        FROM FINANCE__ECONOMICS.CYBERSYN.FINANCIAL_BRANCH_ENTITIES
        WHERE
            "ID_COUNTRY" = 'country/USA'
            AND "STATE_ABBREVIATION" IS NOT NULL
    ),

    -- Snapshot dates required by the question
    snapshot_dates AS (
        SELECT TO_DATE('2020-03-01') AS "SNAPSHOT_DATE" UNION ALL
        SELECT TO_DATE('2021-12-31')
    ),

    -- Count branches active on each snapshot date for every state
    active_counts AS (
        SELECT
            b."STATE_ABBREVIATION",
            s."SNAPSHOT_DATE",
            COUNT(DISTINCT b."ID_RSSD") AS "ACTIVE_COUNT"
        FROM branch_entities b
        JOIN snapshot_dates s
          ON b."START_DATE" <= s."SNAPSHOT_DATE"
         AND (b."END_DATE" IS NULL OR b."END_DATE" >= s."SNAPSHOT_DATE")
        GROUP BY
            b."STATE_ABBREVIATION",
            s."SNAPSHOT_DATE"
    ),

    -- Pivot the two snapshot counts into separate columns
    pivoted AS (
        SELECT
            "STATE_ABBREVIATION",
            MAX(CASE WHEN "SNAPSHOT_DATE" = TO_DATE('2020-03-01') THEN "ACTIVE_COUNT" END) AS "ACTIVE_2020_03_01",
            MAX(CASE WHEN "SNAPSHOT_DATE" = TO_DATE('2021-12-31') THEN "ACTIVE_COUNT" END) AS "ACTIVE_2021_12_31"
        FROM active_counts
        GROUP BY "STATE_ABBREVIATION"
    )

-- Final output with percentage change
SELECT
    "STATE_ABBREVIATION",
    "ACTIVE_2020_03_01",
    "ACTIVE_2021_12_31",
    ROUND(
        100.0 * ("ACTIVE_2021_12_31" - "ACTIVE_2020_03_01")
        / NULLIF("ACTIVE_2020_03_01", 0),
        4
    ) AS "PERCENT_CHANGE"
FROM pivoted
ORDER BY "STATE_ABBREVIATION";