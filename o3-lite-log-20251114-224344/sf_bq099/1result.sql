WITH cpc_filtered AS (   -- 1) keep only publications that have at least one CPC starting with 'A01B3'
    SELECT
        pub."publication_number",
        COALESCE(pub."application_number", pub."publication_number")                           AS "APP_ID",
        COALESCE(NULLIF(pub."filing_date",0), NULLIF(pub."publication_date",0))                AS "RAW_DATE",
        ass.value:"name"::string                                                               AS "ASSIGNEE_NAME",
        pub."country_code"                                                                     AS "COUNTRY_CODE"
    FROM PATENTS.PATENTS."PUBLICATIONS" AS pub
         ,LATERAL FLATTEN(input => pub."cpc")                        cpc      -- unpack CPC symbols
         ,LATERAL FLATTEN(input => pub."assignee_harmonized")        ass      -- unpack assignees
    WHERE cpc.value:"code"::string ILIKE 'A01B3%'                                -- CPC class filter
          AND ass.value:"name" IS NOT NULL
          AND COALESCE(pub."application_number", pub."publication_number") IS NOT NULL
),                                                                               
apps AS (   -- 2) derive year and keep needed fields
    SELECT
        "ASSIGNEE_NAME",
        "APP_ID",
        CAST(FLOOR("RAW_DATE" / 10000) AS INT)  AS "APP_YEAR",   -- convert YYYYMMDD → YYYY
        "COUNTRY_CODE"
    FROM cpc_filtered
    WHERE "RAW_DATE" IS NOT NULL
),
assignee_totals AS (  -- 3) total applications per assignee
    SELECT
        "ASSIGNEE_NAME",
        COUNT(DISTINCT "APP_ID") AS "TOTAL_APPS"
    FROM apps
    GROUP BY "ASSIGNEE_NAME"
),
top3 AS (  -- 4) pick top-3 assignees
    SELECT "ASSIGNEE_NAME", "TOTAL_APPS"
    FROM assignee_totals
    ORDER BY "TOTAL_APPS" DESC, "ASSIGNEE_NAME"
    LIMIT 3
),
assignee_year_counts AS (  -- 5) applications per year for top-3 assignees
    SELECT
        a."ASSIGNEE_NAME",
        a."APP_YEAR",
        COUNT(DISTINCT a."APP_ID") AS "APPS_IN_YEAR"
    FROM apps a
    JOIN top3 t
      ON a."ASSIGNEE_NAME" = t."ASSIGNEE_NAME"
    GROUP BY a."ASSIGNEE_NAME", a."APP_YEAR"
),
best_year_ranked AS (  -- 6) rank years per assignee
    SELECT
        "ASSIGNEE_NAME",
        "APP_YEAR"                        AS "TOP_YEAR",
        "APPS_IN_YEAR",
        ROW_NUMBER() OVER (PARTITION BY "ASSIGNEE_NAME"
                           ORDER BY "APPS_IN_YEAR" DESC, "APP_YEAR") AS rn
    FROM assignee_year_counts
),
best_year AS (  -- 7) keep the best year
    SELECT
        "ASSIGNEE_NAME",
        "TOP_YEAR",
        "APPS_IN_YEAR"
    FROM best_year_ranked
    WHERE rn = 1
),
country_counts AS (  -- 8) country distribution within best year
    SELECT
        a."ASSIGNEE_NAME",
        a."APP_YEAR"        AS "TOP_YEAR",
        a."COUNTRY_CODE",
        COUNT(DISTINCT a."APP_ID") AS "CNT_COUNTRY"
    FROM apps a
    JOIN best_year b
      ON a."ASSIGNEE_NAME" = b."ASSIGNEE_NAME"
     AND a."APP_YEAR"      = b."TOP_YEAR"
    GROUP BY a."ASSIGNEE_NAME", a."APP_YEAR", a."COUNTRY_CODE"
),
country_ranked AS (  -- 9) rank countries per assignee/year
    SELECT
        "ASSIGNEE_NAME",
        "TOP_YEAR",
        "COUNTRY_CODE",
        "CNT_COUNTRY",
        ROW_NUMBER() OVER (PARTITION BY "ASSIGNEE_NAME", "TOP_YEAR"
                           ORDER BY "CNT_COUNTRY" DESC, "COUNTRY_CODE") AS rn
    FROM country_counts
)
-- 10) final output
SELECT
    t."ASSIGNEE_NAME"                              AS "ASSIGNEE_NAME",
    t."TOTAL_APPS"                                 AS "TOTAL_APPLICATIONS",
    b."TOP_YEAR"                                   AS "YEAR_WITH_MOST_APPLICATIONS",
    b."APPS_IN_YEAR"                               AS "APPLICATIONS_IN_THAT_YEAR",
    cr."COUNTRY_CODE"                              AS "TOP_COUNTRY_CODE_IN_THAT_YEAR"
FROM top3 t
JOIN best_year       b  ON t."ASSIGNEE_NAME" = b."ASSIGNEE_NAME"
JOIN country_ranked  cr ON cr."ASSIGNEE_NAME" = b."ASSIGNEE_NAME"
                       AND cr."TOP_YEAR"      = b."TOP_YEAR"
                       AND cr.rn              = 1
ORDER BY t."TOTAL_APPS" DESC, t."ASSIGNEE_NAME";