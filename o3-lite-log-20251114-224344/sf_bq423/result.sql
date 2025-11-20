SELECT "creative_page_url"
FROM (
    SELECT 
        cs."creative_page_url",
        r.value:"times_shown_upper_bound"::INTEGER   AS upper_bound
    FROM GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS cs
    ,    LATERAL FLATTEN( input => PARSE_JSON(cs."region_stats") ) r
    WHERE cs."ad_format_type"                = 'IMAGE'
      AND cs."advertiser_verification_status"= 'VERIFIED'
      AND cs."advertiser_location"           = 'CY'                 -- Cyprus
      AND (cs."topic" = 'Health' OR cs."topic" ILIKE '%Health%')    -- Health topic
      -- Region-specific criteria (Croatia)
      AND r.value:"region_code"::STRING                          = 'HR'
      AND r.value:"first_shown"::DATE  >  '2023-01-01'           -- strictly after
      AND r.value:"last_shown" ::DATE  <  '2024-01-01'           -- strictly before
      AND r.value:"times_shown_availability_date" IS NULL        -- times shown available
      -- Audience-selection methods must all be used (i.e., not UNUSED)
      AND PARSE_JSON(cs."audience_selection_approach_info"):"contextual_signals"::STRING <> 'CRITERIA_UNUSED'
      AND PARSE_JSON(cs."audience_selection_approach_info"):"customer_lists"      ::STRING <> 'CRITERIA_UNUSED'
      AND PARSE_JSON(cs."audience_selection_approach_info"):"demographic_info"    ::STRING <> 'CRITERIA_UNUSED'
      AND PARSE_JSON(cs."audience_selection_approach_info"):"geo_location"        ::STRING <> 'CRITERIA_UNUSED'
      AND PARSE_JSON(cs."audience_selection_approach_info"):"topics_of_interest"  ::STRING <> 'CRITERIA_UNUSED'
)
ORDER BY upper_bound DESC NULLS LAST
LIMIT 1;