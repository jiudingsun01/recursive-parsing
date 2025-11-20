/* Five most–recent removed ads for Croatia (HR) meeting the stated conditions */
WITH per_region AS (
    SELECT
        r."creative_page_url"                                       AS "page_url",
        rs.value:"first_shown"           ::DATE                     AS "first_shown",
        rs.value:"last_shown"            ::DATE                     AS "last_shown",
        rs.value:"times_shown_lower_bound"::INTEGER                 AS "times_shown_lower_bound",
        rs.value:"times_shown_upper_bound"::INTEGER                 AS "times_shown_upper_bound",
        d.value:"removal_reason"                                   AS "removal_reason",
        d.value:"violation_category"                               AS "violation_category",
        r."audience_selection_approach_info"
    FROM GOOGLE_ADS.GOOGLE_ADS_TRANSPARENCY_CENTER.REMOVED_CREATIVE_STATS r
         ,LATERAL FLATTEN(input => r."region_stats") rs            /* expand regions                       */
         ,LATERAL FLATTEN(input => r."disapproval")  d             /* expand disapproval information       */
    WHERE
          rs.value:"region_code" = 'HR'                            /* Croatia only                         */
      AND rs.value:"times_shown_availability_date" IS NULL         /* availability date is null            */
      AND rs.value:"times_shown_lower_bound"  > 10000              /* lower bound > 10 000                 */
      AND rs.value:"times_shown_upper_bound"  < 25000              /* upper bound < 25 000                 */
          /* at least one NON-unused audience-selection approach   */
      AND (
              r."audience_selection_approach_info":"demographic_info"    != 'CRITERIA_UNUSED'
           OR r."audience_selection_approach_info":"geo_location"        != 'CRITERIA_UNUSED'
           OR r."audience_selection_approach_info":"contextual_signals"  != 'CRITERIA_UNUSED'
           OR r."audience_selection_approach_info":"customer_lists"      != 'CRITERIA_UNUSED'
           OR r."audience_selection_approach_info":"topics_of_interest"  != 'CRITERIA_UNUSED'
          )
)
/* keep one row per creative (in case multiple disapproval rows) and pick the latest */
, ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "page_url" ORDER BY "last_shown" DESC) AS rn
    FROM per_region
)
SELECT
    "page_url",
    "first_shown",
    "last_shown",
    "removal_reason",
    "violation_category",
    "times_shown_lower_bound",
    "times_shown_upper_bound"
FROM ranked
WHERE rn = 1
ORDER BY "last_shown" DESC
LIMIT 5;