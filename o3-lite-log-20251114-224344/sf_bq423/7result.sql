WITH candidate_ads AS (
    SELECT
        c."creative_page_url",
        r.value:"times_shown_upper_bound"::NUMBER AS times_shown_upper_bound
    FROM GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS AS c,
         LATERAL FLATTEN( INPUT => PARSE_JSON(c."region_stats") ) AS r
    WHERE
          c."ad_format_type" = 'IMAGE'
      AND c."topic" ILIKE '%Health%'                       -- topic of Health
      AND c."advertiser_location" = 'CY'                  -- advertiser located in Cyprus
      AND c."advertiser_verification_status" = 'VERIFIED' -- verified advertiser
      -- Region-specific requirements
      AND r.value:"region_code"::STRING = 'HR'            -- shown in Croatia
      AND r.value:"times_shown_availability_date" IS NULL -- times-shown data already available
      AND r.value:"first_shown"::DATE  > '2023-01-01'     -- first shown strictly after 2023-01-01
      AND r.value:"last_shown" ::DATE  < '2024-01-01'     -- last  shown strictly before 2024-01-01
      -- Audience-selection approaches: none are UNUSED
      AND PARSE_JSON(c."audience_selection_approach_info"):"demographic_info"      ::STRING != 'CRITERIA_UNUSED'
      AND PARSE_JSON(c."audience_selection_approach_info"):"geo_location"          ::STRING != 'CRITERIA_UNUSED'
      AND PARSE_JSON(c."audience_selection_approach_info"):"contextual_signals"    ::STRING != 'CRITERIA_UNUSED'
      AND PARSE_JSON(c."audience_selection_approach_info"):"customer_lists"        ::STRING != 'CRITERIA_UNUSED'
      AND PARSE_JSON(c."audience_selection_approach_info"):"topics_of_interest"    ::STRING != 'CRITERIA_UNUSED'
)

SELECT "creative_page_url"
FROM   candidate_ads
QUALIFY ROW_NUMBER() OVER (ORDER BY times_shown_upper_bound DESC) = 1;