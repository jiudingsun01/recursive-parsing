WITH road_lengths AS (
    SELECT
        "CLASS",
        "SUBCLASS",
        CASE 
            WHEN LEFT("QUADKEY", 8) = '12020210' THEN 'Amsterdam'
            WHEN LEFT("QUADKEY", 8) = '12020211' THEN 'Rotterdam'
        END                                   AS "CITY",
        TRY_TO_DECIMAL("LENGTH_M")            AS "LEN_M"
    FROM NETHERLANDS_OPEN_MAP_DATA.NETHERLANDS.V_ROAD
    WHERE LEFT("QUADKEY", 8) IN ('12020210', '12020211')
      AND "LENGTH_M" IS NOT NULL
)

SELECT
    "CLASS",
    "SUBCLASS",
    ROUND(SUM(CASE WHEN "CITY" = 'Amsterdam' THEN "LEN_M" END), 4)  AS "AMSTERDAM_LENGTH_M",
    ROUND(SUM(CASE WHEN "CITY" = 'Rotterdam' THEN "LEN_M" END), 4)  AS "ROTTERDAM_LENGTH_M"
FROM road_lengths
GROUP BY
    "CLASS",
    "SUBCLASS"
ORDER BY
    "CLASS",
    "SUBCLASS";