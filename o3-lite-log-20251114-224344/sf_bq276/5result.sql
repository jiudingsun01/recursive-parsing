/* --------------------------------------------------------------
   Ports in region 6585 that lie within U.S. states and have been
   impacted (≤ 50 NM) by named North-Atlantic storms with
        • USA_WIND  ≥ 35 kt
        • USA_SSPS  ≥ 0  (minimal TS or higher)
   ----------------------------------------------------------------
   Output:
        PORT_NAME
        STATE_NAME
        YEARS (distinct, comma-separated)
        COUNT OF DISTINCT STORMS
        STORM NAMES (distinct, comma-separated)
        AVERAGE CATEGORY
        AVERAGE WIND SPEED (kt)
        PORT GEOMETRY
        UNION OF STORM POINT GEOMETRIES
-----------------------------------------------------------------*/
WITH
/* 1. U.S. ports in region 6585 and their containing state */
ports AS (
    SELECT
        p."index_number",
        p."port_name",
        p."port_geom",
        st."state_name"
    FROM NOAA_PORTS.GEO_INTERNATIONAL_PORTS."WORLD_PORT_INDEX" AS p
    JOIN NOAA_PORTS.GEO_US_BOUNDARIES."STATES"                AS st
      ON ST_WITHIN(
            TO_GEOGRAPHY(p."port_geom"),
            TO_GEOGRAPHY(st."state_geom")
         )
    WHERE p."region_number" = '6585'
      AND p."country" = 'US'
),
/* 2. North-Atlantic storm points that meet intensity criteria */
hurricane_pts AS (
    SELECT
        h."sid",
        h."name",
        h."season",          -- year
        h."usa_wind",
        h."usa_sshs",
        TO_GEOGRAPHY(ST_MAKEPOINT(h."longitude", h."latitude")) AS storm_geom
    FROM NOAA_PORTS.NOAA_HURRICANES."HURRICANES" AS h
    WHERE h."basin" = 'NA'
      AND h."name" IS NOT NULL
      AND UPPER(h."name") NOT LIKE '%NOT_NAMED%'
      AND h."usa_wind" >= 35     -- >= 35 kt
      AND h."usa_sshs" >= 0      -- >= minimal TS
),
/* 3. Pair each port with nearby storm points (<= 50 NM ≈ 92,600 m) */
port_storm AS (
    SELECT
        p."index_number",
        p."port_name",
        p."state_name",
        p."port_geom",
        h."sid",
        h."name"      AS storm_name,
        h."season"    AS storm_year,
        h."usa_wind"  AS storm_wind,
        h."usa_sshs"  AS storm_cat,
        h.storm_geom
    FROM ports         AS p
    JOIN hurricane_pts AS h
      ON ST_DISTANCE(
             TO_GEOGRAPHY(p."port_geom"),
             h.storm_geom
         ) <= 92600   -- 50 nautical miles in metres
)
/* 4. Aggregate metrics per port */
SELECT
    ps."port_name"                                          AS port_name,
    ps."state_name"                                         AS state_name,
    LISTAGG(DISTINCT storm_year, ', ')        AS storm_years,
    COUNT(DISTINCT ps."sid")                  AS distinct_storm_count,
    LISTAGG(DISTINCT storm_name, ', ')        AS storm_names,
    ROUND(AVG(storm_cat), 2)                  AS avg_storm_category,
    ROUND(AVG(storm_wind), 2)                 AS avg_wind_speed_knots,
    ps."port_geom"                            AS port_geometry,
    ST_UNION_AGG(ps.storm_geom)               AS storms_geometry
FROM port_storm ps
GROUP BY
    ps."port_name",
    ps."state_name",
    ps."port_geom";