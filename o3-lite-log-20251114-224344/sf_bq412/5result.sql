WITH region_data AS (
    -- 1. Expand the per–region statistics and keep only Croatia (region code 'HR')
    SELECT
        r."creative_page_url",
        reg.value:"first_shown"::DATE                   AS first_shown,
        reg.value:"last_shown"::DATE                    AS last_shown,
        reg.value:"times_shown_availability_date"       AS times_shown_availability_date,
        reg.value:"times_shown_lower_bound"::INT        AS times_shown_lower_bound,
        reg.value:"times_shown_upper_bound"::INT        AS times_shown_upper_bound,
        r."audience_selection_approach_info"            AS audience_info,
        r."disapproval"                                 AS disapproval
    FROM GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.REMOVED_CREATIVE_STATS r,
         LATERAL FLATTEN(input => r."region_stats") reg
    WHERE reg.value:"region_code"::STRING = 'HR'
),
audience_expanded AS (
    -- 2. Break out the audience-selection approach flags for easy filtering
    SELECT
        rd.*,
        rd.audience_info:"contextual_signals"::STRING   AS contextual_signals,
        rd.audience_info:"customer_lists"::STRING       AS customer_lists,
        rd.audience_info:"demographic_info"::STRING     AS demographic_info,
        rd.audience_info:"geo_location"::STRING         AS geo_location,
        rd.audience_info:"topics_of_interest"::STRING   AS topics_of_interest
    FROM region_data rd
),
disapproval_extracted AS (
    -- 3. Pull removal_reason and violation_category (take the first entry if multiple)
    SELECT
        ae.*,
        dis.value:"removal_reason"::STRING              AS removal_reason,
        dis.value:"violation_category"::STRING          AS violation_category,
        ROW_NUMBER() OVER (PARTITION BY ae."creative_page_url"
                           ORDER BY dis.index)          AS dis_rank
    FROM audience_expanded ae,
         LATERAL FLATTEN(input => ae.disapproval) dis
)
-- 4. Final filter, ordering, and limiting to the five most-recent removals
SELECT
    "creative_page_url"                AS page_url,
    first_shown,
    last_shown,
    removal_reason,
    violation_category,
    times_shown_lower_bound,
    times_shown_upper_bound
FROM disapproval_extracted
WHERE dis_rank = 1                                            -- keep a single disapproval record per ad
  AND times_shown_availability_date IS NULL                   -- availability date must be null
  AND times_shown_lower_bound  > 10000                        -- lower bound > 10 000
  AND times_shown_upper_bound  < 25000                        -- upper bound < 25 000
  AND (                                                        -- at least one audience approach is not unused
        contextual_signals  != 'CRITERIA_UNUSED'
     OR customer_lists      != 'CRITERIA_UNUSED'
     OR demographic_info    != 'CRITERIA_UNUSED'
     OR geo_location        != 'CRITERIA_UNUSED'
     OR topics_of_interest  != 'CRITERIA_UNUSED'
  )
ORDER BY last_shown DESC
LIMIT 5;