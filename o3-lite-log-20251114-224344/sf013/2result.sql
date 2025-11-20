WITH
-- Total road lengths per (class, subclass) within Amsterdam’s quadkey prefix 12020210
amsterdam AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        ROUND(SUM(TRY_TO_DOUBLE("LENGTH_M")), 4) AS "AMSTERDAM_LENGTH_M"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_ROAD
    WHERE "QUADKEY" LIKE '12020210%'      -- Amsterdam area
      AND "LENGTH_M" IS NOT NULL
    GROUP BY
        "CLASS",
        "SUBCLASS"
),

-- Total road lengths per (class, subclass) within Rotterdam’s quadkey prefix 12020211
rotterdam AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        ROUND(SUM(TRY_TO_DOUBLE("LENGTH_M")), 4) AS "ROTTERDAM_LENGTH_M"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_ROAD
    WHERE "QUADKEY" LIKE '12020211%'      -- Rotterdam area
      AND "LENGTH_M" IS NOT NULL
    GROUP BY
        "CLASS",
        "SUBCLASS"
)

-- Combine results side-by-side
SELECT
    COALESCE(a."CLASS", r."CLASS")        AS "CLASS",
    COALESCE(a."SUBCLASS", r."SUBCLASS")  AS "SUBCLASS",
    a."AMSTERDAM_LENGTH_M",
    r."ROTTERDAM_LENGTH_M"
FROM amsterdam a
FULL OUTER JOIN rotterdam r
  ON a."CLASS" = r."CLASS"
 AND a."SUBCLASS" = r."SUBCLASS"
ORDER BY
    "CLASS",
    "SUBCLASS";