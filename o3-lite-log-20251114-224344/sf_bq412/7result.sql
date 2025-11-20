WITH hr_ads AS (
    SELECT
        r."creative_page_url",
        region.value:first_shown::date          AS first_shown_time,
        region.value:last_shown::date           AS last_shown_time,
        region.value:times_shown_lower_bound::int  AS times_shown_lower_bound,
        region.value:times_shown_upper_bound::int  AS times_shown_upper_bound,
        dis.value:removal_reason::string        AS removal_reason,
        dis.value:violation_category::string    AS violation_category
    FROM GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER."REMOVED_CREATIVE_STATS" r
         , LATERAL FLATTEN(input => r."region_stats")  region
         , LATERAL FLATTEN(input => r."disapproval")   dis
    WHERE region.value:region_code::string = 'HR'
      AND region.value:times_shown_lower_bound::int  > 10000
      AND region.value:times_shown_upper_bound::int  < 25000
      AND region.value:times_shown_availability_date IS NULL
      AND (
            COALESCE(r."audience_selection_approach_info":contextual_signals, 'CRITERIA_UNUSED')::string       <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":customer_lists,      'CRITERIA_UNUSED')::string       <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":demographic_info,    'CRITERIA_UNUSED')::string       <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":geo_location,        'CRITERIA_UNUSED')::string       <> 'CRITERIA_UNUSED'
         OR COALESCE(r."audience_selection_approach_info":topics_of_interest,  'CRITERIA_UNUSED')::string       <> 'CRITERIA_UNUSED'
          )
),
deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "creative_page_url" ORDER BY last_shown_time DESC) AS rn
    FROM hr_ads
)
SELECT
    "creative_page_url"               AS "page_url",
    first_shown_time                  AS "first_shown_time",
    last_shown_time                   AS "last_shown_time",
    removal_reason                    AS "removal_reason",
    violation_category                AS "violation_category",
    times_shown_lower_bound           AS "times_shown_lower_bound",
    times_shown_upper_bound           AS "times_shown_upper_bound"
FROM deduped
WHERE rn = 1
ORDER BY last_shown_time DESC
LIMIT 5;