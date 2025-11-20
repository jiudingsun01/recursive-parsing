WITH eligible_ads AS (
    SELECT
        c."creative_page_url",
        region.value:"times_shown_upper_bound"::NUMBER   AS upper_bound
    FROM
        GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS c,
        LATERAL FLATTEN (INPUT => c."region_stats") AS region
    WHERE
        /* 1.  Ad-level filters */
        c."ad_format_type"                 = 'IMAGE'
        AND c."topic"                      = 'Health'
        AND c."advertiser_verification_status" = 'VERIFIED'
        AND c."advertiser_location"        = 'CY'
        
        /* 2.  Audience selection criteria – none may be UNUSED */
        AND c."audience_selection_approach_info":"contextual_signals"::STRING  <> 'CRITERIA_UNUSED'
        AND c."audience_selection_approach_info":"customer_lists"::STRING      <> 'CRITERIA_UNUSED'
        AND c."audience_selection_approach_info":"demographic_info"::STRING    <> 'CRITERIA_UNUSED'
        AND c."audience_selection_approach_info":"geo_location"::STRING        <> 'CRITERIA_UNUSED'
        AND c."audience_selection_approach_info":"topics_of_interest"::STRING  <> 'CRITERIA_UNUSED'
        
        /* 3.  Region-level filters (Croatia = HR) */
        AND region.value:"region_code"::STRING = 'HR'
        AND region.value:"times_shown_availability_date" IS NULL      -- times-shown data available
        AND TO_DATE(region.value:"first_shown"::STRING)  >  '2023-01-01'
        AND TO_DATE(region.value:"last_shown" ::STRING)  <  '2024-01-01'
)
SELECT
    "creative_page_url"
FROM (
    SELECT
        "creative_page_url",
        upper_bound,
        ROW_NUMBER() OVER (ORDER BY upper_bound DESC) AS rn
    FROM
        eligible_ads
)
WHERE rn = 1;