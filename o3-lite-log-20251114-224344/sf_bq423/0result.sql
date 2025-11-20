WITH base AS (
    SELECT
        cs."creative_page_url",
        FLATTENED_REGION.value        AS reg,                               -- one element of region_stats array
        PARSE_JSON(cs."audience_selection_approach_info") AS asi            -- audience-selection JSON
    FROM  GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.CREATIVE_STATS cs,
          LATERAL FLATTEN( input => PARSE_JSON(cs."region_stats") ) FLATTENED_REGION
    WHERE cs."ad_format_type"               = 'IMAGE'
      AND cs."topic"                        = 'Health'
      AND cs."advertiser_verification_status" = 'VERIFIED'
      AND cs."advertiser_location"          = 'CY'
),  -- filter on region-specific criteria and audience-selection utilisation
filtered AS (
    SELECT
        "creative_page_url",
        reg:"times_shown_upper_bound"::NUMBER AS upper_bound
    FROM base
    WHERE reg:"region_code"::STRING                        = 'HR'                       -- Croatia
      AND reg:"times_shown_availability_date"              IS NULL                     -- times-shown data already available
      AND TO_DATE(reg:"first_shown"::STRING)  > DATE '2023-01-01'                      -- strictly after 1-Jan-2023
      AND TO_DATE(reg:"last_shown" ::STRING)  < DATE '2024-01-01'                      -- strictly before 1-Jan-2024

      -- every audience-selection method used (none are 'CRITERIA_UNUSED')
      AND asi:"contextual_signals"::STRING    <> 'CRITERIA_UNUSED'
      AND asi:"customer_lists"     ::STRING    <> 'CRITERIA_UNUSED'
      AND asi:"demographic_info"   ::STRING    <> 'CRITERIA_UNUSED'
      AND asi:"geo_location"       ::STRING    <> 'CRITERIA_UNUSED'
      AND asi:"topics_of_interest" ::STRING    <> 'CRITERIA_UNUSED'
)

SELECT "creative_page_url"
FROM   filtered
ORDER BY upper_bound DESC NULLS LAST
LIMIT 1;