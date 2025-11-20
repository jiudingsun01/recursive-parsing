/* ---------------------------------------------------------------
   Ports in region 6585 (U.S. only) that have experienced
   North-Atlantic named storms (wind ≥ 35 kt, USA_SSHS ≥ 0).

   Returned for each port:
     • port_name
     • state_name
     • storm_years           – distinct list of years
     • distinct_storm_count  – number of distinct storms
     • storm_names           – distinct list of storm names
     • avg_storm_category    – average USA_SSHS (Saffir-Simpson)
     • avg_wind_speed        – average USA_WIND (kt)
     • port_geometry         – port point geometry
     • storms_geometry       – union of all qualifying storm points
-----------------------------------------------------------------*/
WITH ports_us AS (
    /* 1.  Ports in region 6585 that lie inside a U.S. state */
    SELECT  w."index_number",
            w."port_name",
            w."port_geom",
            st."state_name"
    FROM    NOAA_PORTS.GEO_INTERNATIONAL_PORTS."WORLD_PORT_INDEX" AS w
    JOIN    NOAA_PORTS.GEO_US_BOUNDARIES."STATES"                 AS st
          ON ST_WITHIN(
                 TO_GEOGRAPHY(w."port_geom"),
                 TO_GEOGRAPHY(st."state_geom")
             )
    WHERE   w."region_number" = '6585'
      AND   w."country"       = 'US'
),
storm_pts AS (
    /* 2.  North-Atlantic storm best-track points meeting criteria */
    SELECT  "sid",
            "name",
            "usa_wind",
            "usa_sshs",
            EXTRACT(YEAR FROM TO_TIMESTAMP_NTZ("iso_time"/1000)) AS storm_year,
            TO_GEOGRAPHY('POINT(' || "longitude" || ' ' || "latitude" || ')') AS storm_geom
    FROM    NOAA_PORTS.NOAA_HURRICANES."HURRICANES"
    WHERE   "basin"     = 'NA'
      AND   "usa_wind" >= 35          -- ≥ tropical-storm force (kt)
      AND   "usa_sshs" >= 0           -- ≥ minimal TS on Saffir-Simpson
      AND   "name" IS NOT NULL
      AND   UPPER("name") <> 'NOT_NAMED'
),
port_storm_match AS (
    /* 3.  Storm points within 50 nmi (≈ 92 600 m) of each port */
    SELECT  p."index_number",
            p."port_name",
            p."state_name",
            s."sid",
            s."name"          AS storm_name,
            s.storm_year,
            s."usa_sshs"      AS storm_category,
            s."usa_wind"      AS wind_speed,
            p."port_geom",
            s.storm_geom
    FROM    ports_us  AS p
    JOIN    storm_pts AS s
      ON    ST_DISTANCE(
                TO_GEOGRAPHY(p."port_geom"),
                s.storm_geom
             ) <= (50 * 1852)     -- 50 nautical miles in metres
)
SELECT
    "port_name",
    "state_name",
    ARRAY_AGG(DISTINCT storm_year)                AS storm_years,
    COUNT(DISTINCT "sid")                         AS distinct_storm_count,
    ARRAY_AGG(DISTINCT storm_name)                AS storm_names,
    ROUND(AVG(storm_category), 2)                 AS avg_storm_category,
    ROUND(AVG(wind_speed),    2)                  AS avg_wind_speed,
    "port_geom"                                   AS port_geometry,
    ST_UNION_AGG(storm_geom)                      AS storms_geometry
FROM port_storm_match
GROUP BY
    "port_name",
    "state_name",
    "port_geom"
ORDER BY
    "state_name",
    "port_name";