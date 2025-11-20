WITH flattened AS (
    SELECT
        cs."creative_page_url",
        rs.value:"times_shown_upper_bound"::INTEGER AS times_shown_upper_bound
    FROM
        GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS cs,
        LATERAL FLATTEN(input => cs."region_stats") rs
    WHERE
        /* ad-level requirements */
        cs."ad_format_type"                = 'IMAGE'
        AND cs."topic"                     = 'Health'
        AND cs."advertiser_verification_status" = 'VERIFIED'
        AND cs."advertiser_location"       = 'CY'

        /* region-level requirements (Croatia) */
        AND rs.value:"region_code"::STRING             = 'HR'
        AND rs.value:"times_shown_availability_date" IS NULL      -- times-shown data already available
        AND rs.value:"first_shown"::DATE  > '2023-01-01'
        AND rs.value:"last_shown"::DATE   < '2024-01-01'

        /* targeting selection: none may be UNUSED */
        AND COALESCE(cs."audience_selection_approach_info":"demographic_info"::STRING,     '') <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"geo_location"::STRING,         '') <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"contextual_signals"::STRING,   '') <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"customer_lists"::STRING,       '') <> 'CRITERIA_UNUSED'
        AND COALESCE(cs."audience_selection_approach_info":"topics_of_interest"::STRING,   '') <> 'CRITERIA_UNUSED'
)

SELECT "creative_page_url"
FROM   flattened
ORDER  BY times_shown_upper_bound DESC NULLS LAST
LIMIT  1;