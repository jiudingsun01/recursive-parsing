WITH ASSIGNEE_PUBLICATIONS AS (          -- all publications having at least one CPC code that starts with 'A61'
    SELECT
        ah.value:"name"::string                  AS "ASSIGNEE_NAME",
        p."publication_number"                  AS "PUB_NUM",
        FLOOR(p."filing_date" / 10000)          AS "FILING_YEAR"   -- e.g. 19991231 -> 1999
    FROM PATENTS.PATENTS.PUBLICATIONS  AS p
         ,LATERAL FLATTEN(input => p."cpc")              c          -- explode CPC codes
         ,LATERAL FLATTEN(input => p."assignee_harmonized") ah      -- explode assignees
    WHERE c.value:"code"::string LIKE 'A61%'                        -- CPC category A61
      AND p."filing_date" IS NOT NULL
      AND p."filing_date" > 0
),

TOP_ASSIGNEE AS (                      -- assignee with the most A61-category applications
    SELECT
        "ASSIGNEE_NAME",
        COUNT(DISTINCT "PUB_NUM") AS "TOTAL_APPS"
    FROM ASSIGNEE_PUBLICATIONS
    GROUP BY "ASSIGNEE_NAME"
    ORDER BY "TOTAL_APPS" DESC
    LIMIT 1
),

YEARLY_COUNTS AS (                     -- how many filings per year for that top assignee
    SELECT
        ap."FILING_YEAR",
        COUNT(DISTINCT ap."PUB_NUM") AS "APPS_IN_YEAR"
    FROM ASSIGNEE_PUBLICATIONS ap
    JOIN TOP_ASSIGNEE ta
      ON ap."ASSIGNEE_NAME" = ta."ASSIGNEE_NAME"
    GROUP BY ap."FILING_YEAR"
)

-- final answer: the year with the highest number of filings
SELECT
    "FILING_YEAR"
FROM YEARLY_COUNTS
ORDER BY "APPS_IN_YEAR" DESC, "FILING_YEAR"
LIMIT 1;