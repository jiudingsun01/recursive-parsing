/* ===============================================================
   Ports in Region 6585 (U.S. only) that experienced North-Atlantic
   named storms (≥35 kt, SSHS ≥ TS) within 50 nautical miles.
   Output: port, state, years hit, storm count, storm names,
           average category, average wind, port geometry,
           unioned geometry of storm locations near the port.
==================================================================*/

WITH ports_in_us AS (
    /* Step 1: ports from region 6585 that lie within any U.S. state */
    SELECT
        p."index_number",
        p."port_name",
        TO_GEOGRAPHY(p."port_geom")      AS port_geo,
        s."state_name"
    FROM NOAA_PORTS.GEO_INTERNATIONAL_PORTS."WORLD_PORT_INDEX" p
    JOIN NOAA_PORTS.GEO_US_BOUNDARIES."STATES" s
          ON ST_WITHIN( TO_GEOGRAPHY(p."port_geom"),
                        TO_GEOGRAPHY(s."state_geom") )
    WHERE p."region_number" = '6585'
),

storms_filtered AS (
    /* Step 2: North-Atlantic storms meeting intensity criteria */
    SELECT
        "sid",
        "name"                                           AS storm_name,
        "usa_wind",
        "usa_sshs",
        YEAR( TO_TIMESTAMP_LTZ("iso_time"/1000000) )     AS storm_year,
        "latitude",
        "longitude",
        TO_GEOGRAPHY( ST_MAKEPOINT("longitude","latitude") ) AS storm_geo
    FROM NOAA_PORTS.NOAA_HURRICANES."HURRICANES"
    WHERE "basin"      = 'NA'
      AND "usa_wind"  >= 35
      AND "usa_sshs"  >= 0          -- at least Tropical-Storm strength
      AND "name"      IS NOT NULL
      AND "name"     <> 'NOT_NAMED'
      AND "latitude"  IS NOT NULL
      AND "longitude" IS NOT NULL
),

port_storm_hits AS (
    /* Step 3: storm points within 50 nmi (≈ 92.6 km) of a port */
    SELECT
        pu."index_number",
        pu."port_name",
        pu."state_name",
        pu.port_geo,
        sf."sid",
        sf.storm_name,
        sf.storm_year,
        sf."usa_sshs",
        sf."usa_wind",
        sf.storm_geo
    FROM ports_in_us      pu
    JOIN storms_filtered  sf
          ON ST_DISTANCE(pu.port_geo, sf.storm_geo) <= 92600   -- 50 nmi in metres
),

port_aggregates AS (
    /* Step 4: aggregate storm info per port */
    SELECT
        "index_number",
        ARRAY_AGG(DISTINCT storm_year)                 AS distinct_years,
        COUNT(DISTINCT "sid")                          AS distinct_storm_count,
        ARRAY_AGG(DISTINCT storm_name)                 AS distinct_storm_names,
        ROUND(AVG("usa_sshs"), 4)                      AS avg_ss_category,
        ROUND(AVG("usa_wind"), 4)                      AS avg_wind_speed_knots,
        ST_UNION_AGG(storm_geo)                        AS storms_geometry
    FROM port_storm_hits
    GROUP BY "index_number"
)

SELECT
    pu."port_name",
    pu."state_name",
    pa.distinct_years,
    pa.distinct_storm_count,
    pa.distinct_storm_names,
    pa.avg_ss_category,
    pa.avg_wind_speed_knots,
    pu.port_geo           AS port_geometry,
    pa.storms_geometry    AS storms_geometry
FROM ports_in_us      pu
JOIN port_aggregates   pa
      ON pu."index_number" = pa."index_number"
ORDER BY
    pu."port_name";