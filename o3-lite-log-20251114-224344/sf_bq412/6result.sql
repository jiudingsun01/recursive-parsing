SELECT
    r."creative_page_url"                         AS "page_url",
    region.value:"first_shown"::DATE              AS "first_shown",
    region.value:"last_shown"::DATE               AS "last_shown",
    disp.value:"removal_reason"::STRING           AS "removal_reason",
    disp.value:"violation_category"::STRING       AS "violation_category",
    region.value:"times_shown_lower_bound"::NUMBER  AS "times_shown_lower_bound",
    region.value:"times_shown_upper_bound"::NUMBER  AS "times_shown_upper_bound"
FROM
    GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER."REMOVED_CREATIVE_STATS"  r
        , LATERAL FLATTEN(INPUT => r."region_stats")                    region
        , LATERAL FLATTEN(INPUT => r."disapproval", OUTER => TRUE)      disp
WHERE
        region.value:"region_code"::STRING = 'HR'                                        -- Croatia
    AND region.value:"times_shown_lower_bound"::NUMBER > 10000
    AND region.value:"times_shown_upper_bound"::NUMBER < 25000
    AND region.value:"times_shown_availability_date" IS NULL                            -- availability date must be null
    AND (
            COALESCE(r."audience_selection_approach_info":"demographic_info"::STRING,       'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":"geo_location"::STRING,           'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":"contextual_signals"::STRING,     'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":"customer_lists"::STRING,         'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":"topics_of_interest"::STRING,     'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
        )
ORDER BY
    region.value:"last_shown"::DATE DESC
LIMIT 5;