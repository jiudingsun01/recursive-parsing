WITH region_expanded AS (
    SELECT
        cs."creative_page_url",
        cs."audience_selection_approach_info",
        PARSE_JSON(cs."audience_selection_approach_info")               AS asa_json,
        region.value:"region_code"::STRING                              AS region_code,
        region.value:"first_shown"::DATE                                AS first_shown,
        region.value:"last_shown"::DATE                                 AS last_shown,
        region.value:"times_shown_upper_bound"::NUMBER                  AS times_shown_upper_bound,
        region.value:"times_shown_availability_date"::STRING            AS times_shown_availability_date
    FROM
        "GOOGLE_ADS"."GOOGLE_ADS_TRANSPARENCY_CENTER"."CREATIVE_STATS" cs,
        LATERAL FLATTEN(INPUT => PARSE_JSON(cs."region_stats"))         region
    WHERE
        cs."ad_format_type" = 'IMAGE'
        AND cs."advertiser_verification_status" = 'VERIFIED'
        AND cs."advertiser_location" = 'CY'            -- Cyprus
        AND LOWER(cs."topic") LIKE '%health%'          -- Health topic
), filtered_ads AS (
    SELECT *
    FROM   region_expanded
    WHERE
        region_code = 'HR'                             -- Croatia
        AND times_shown_availability_date IS NULL      -- times_shown data available
        AND first_shown  > '2023-01-01'                -- strictly after Jan-01-2023
        AND last_shown   < '2024-01-01'                -- strictly before Jan-01-2024
        AND asa_json:"contextual_signals"::STRING  <> 'CRITERIA_UNUSED'
        AND asa_json:"customer_lists"::STRING      <> 'CRITERIA_UNUSED'
        AND asa_json:"demographic_info"::STRING    <> 'CRITERIA_UNUSED'
        AND asa_json:"geo_location"::STRING        <> 'CRITERIA_UNUSED'
        AND asa_json:"topics_of_interest"::STRING  <> 'CRITERIA_UNUSED'
)
SELECT
    "creative_page_url"
FROM
    filtered_ads
QUALIFY
    ROW_NUMBER() OVER (ORDER BY times_shown_upper_bound DESC NULLS LAST) = 1;