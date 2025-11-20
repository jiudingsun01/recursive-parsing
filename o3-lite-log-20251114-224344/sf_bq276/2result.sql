/* ------------------------------------------------------------------
   Ports in region 6585 that lie within U.S. state boundaries and
   have been affected by named North-Atlantic storms with:
        • Wind ≥ 35 kt
        • USA_SSHS ≥ 0   (minimal tropical-storm strength)
   ------------------------------------------------------------------ */

WITH ports_us AS (        /* Ports in region 6585 located inside a U.S. state */
    SELECT
        p."index_number",
        p."port_name",
        TO_GEOGRAPHY(p."port_geom")                              AS port_geog,
        ST_ASWKT(TO_GEOGRAPHY(p."port_geom"))                    AS port_wkt,
        s."state_name",
        s."state"
    FROM NOAA_PORTS.GEO_INTERNATIONAL_PORTS."WORLD_PORT_INDEX" p
    JOIN NOAA_PORTS.GEO_US_BOUNDARIES."STATES" s
      ON ST_WITHIN(
            TO_GEOGRAPHY(p."port_geom"),
            TO_GEOGRAPHY(s."state_geom")
         )
    WHERE p."region_number" = '6585'
),
storms_na AS (            /* North-Atlantic named storms of required strength */
    SELECT
        h."sid",
        h."name",
        h."season",
        h."usa_wind",
        h."usa_sshs",
        h."longitude",
        h."latitude",
        TO_GEOGRAPHY(ST_MAKEPOINT(h."longitude", h."latitude")) AS storm_geog,
        ST_ASWKT(TO_GEOGRAPHY(ST_MAKEPOINT(h."longitude", h."latitude"))) AS storm_wkt,
        s."state",
        s."state_name"
    FROM NOAA_PORTS.NOAA_HURRICANES."HURRICANES" h
    JOIN NOAA_PORTS.GEO_US_BOUNDARIES."STATES" s
      ON ST_WITHIN(
            TO_GEOGRAPHY(ST_MAKEPOINT(h."longitude", h."latitude")),
            TO_GEOGRAPHY(s."state_geom")
         )
    WHERE h."basin" = 'NA'
      AND h."usa_wind" >= 35
      AND h."usa_sshs" >= 0
      AND h."name" IS NOT NULL
      AND TRIM(h."name") NOT IN ('', 'NOT_NAMED', 'UNNAMED')
)
SELECT
    p."port_name"                                                       AS port_name,
    p."state_name"                                                      AS state_name,
    LISTAGG(DISTINCT storms."season", ', ')       AS years_impacted,
    COUNT(DISTINCT storms."sid")                                   AS distinct_storm_count,
    LISTAGG(DISTINCT storms."name", ', ')         AS distinct_storm_names,
    ROUND(AVG(storms."usa_sshs"), 2)              AS avg_storm_category,
    ROUND(AVG(storms."usa_wind"), 2)              AS avg_wind_speed_knots,
    p.port_wkt                                                        AS port_geometry_wkt,
    LISTAGG(DISTINCT storms.storm_wkt, '; ')      AS storm_geometries_wkt
FROM ports_us  p
JOIN storms_na storms
  ON storms."state" = p."state"
GROUP BY
    p."port_name",
    p."state_name",
    p.port_wkt
ORDER BY
    p."state_name",
    p."port_name";