WITH eligible_ads AS (
    SELECT
        cs."creative_page_url",
        region.value:"times_shown_upper_bound"::NUMBER AS times_shown_upper_bound
    FROM
        GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS cs,
        LATERAL FLATTEN(input => cs."region_stats") region
    WHERE
        /* basic ad-level filters */
        cs."ad_format_type"               = 'IMAGE'
        AND cs."topic"                    = 'Health'
        AND cs."advertiser_verification_status" = 'VERIFIED'
        AND cs."advertiser_location"      = 'CY'
        
        /* region-level filters (Croatia) */
        AND region.value:"region_code"::STRING = 'HR'
        AND region.value:"times_shown_availability_date" IS NULL     -- times-shown data already available
        AND region.value:"first_shown"::DATE  > '2023-01-01'
        AND region.value:"last_shown"::DATE   < '2024-01-01'
        AND region.value:"times_shown_upper_bound" IS NOT NULL       -- we need a value to rank on
        
        /* targeting methods must all be used (not UNUSED) */
        AND COALESCE(cs."audience_selection_approach_info":"demographic_info"::STRING,      'CRITERIA_UNUSED')         <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"geo_location"::STRING,           'CRITERIA_UNUSED')         <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"contextual_signals"::STRING,     'CRITERIA_UNUSED')         <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"customer_lists"::STRING,         'CRITERIA_UNUSED')         <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"topics_of_interest"::STRING,     'CRITERIA_UNUSED')         <> 'CRITERIA_UNUSED'
)

SELECT
    "creative_page_url"
FROM
    eligible_ads
ORDER BY
    times_shown_upper_bound DESC
LIMIT 1;