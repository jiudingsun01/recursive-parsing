WITH croatia_health_image_ads AS (
    SELECT
        cs."creative_page_url",
        TO_NUMBER(rs.value:"times_shown_upper_bound") AS times_shown_upper_bound
    FROM
        GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS cs,
        LATERAL FLATTEN(INPUT => cs."region_stats") rs
    WHERE
        /* basic ad-level filters */
        cs."ad_format_type" = 'IMAGE'
        AND cs."topic" = 'Health'
        AND cs."advertiser_verification_status" = 'VERIFIED'
        AND cs."advertiser_location" = 'CY'
        
        /* region-level (Croatia) filters */
        AND rs.value:"region_code"::STRING = 'HR'
        AND TO_DATE(rs.value:"first_shown"::STRING)  > '2023-01-01'
        AND TO_DATE(rs.value:"last_shown"::STRING)   < '2024-01-01'
        AND rs.value:"times_shown_availability_date" IS NULL
        
        /* audience-selection requirements (no method = CRITERIA_UNUSED) */
        AND COALESCE(cs."audience_selection_approach_info":"contextual_signals"::STRING,'CRITERIA_UNUSED') <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"customer_lists"::STRING,'CRITERIA_UNUSED')    <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"demographic_info"::STRING,'CRITERIA_UNUSED')  <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"geo_location"::STRING,'CRITERIA_UNUSED')      <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"topics_of_interest"::STRING,'CRITERIA_UNUSED')<> 'CRITERIA_UNUSED'
)

SELECT
    "creative_page_url"
FROM
    croatia_health_image_ads
ORDER BY
    times_shown_upper_bound DESC NULLS LAST
LIMIT 1;