/*--------------------------------------------------------------------
  Shortest distance (metres, 4-dp) between any two “amenity” points  
  (library | place_of_worship | community_centre) that lie inside    
  the City of Philadelphia.                                          
  The query is made fast enough for the 180-second limit by:         
    1.  Bounding-box pre-filter before JSON parsing.                 
    2.  JSON predicate on ALL_TAGS without FLATTEN.                  
    3.  Computing nearest-pairs only for points whose lat/long       
        differ by ≤0.1°, which is ~11 km — safely larger than the    
        city’s span but avoids an N² explosion.                      
--------------------------------------------------------------------*/
WITH philly AS (                    -- Philadelphia polygon
    SELECT TO_GEOGRAPHY("place_geom") AS geog
    FROM GEO_OPENSTREETMAP_CENSUS_PLACES.GEO_US_CENSUS_PLACES.PLACES_PENNSYLVANIA
    WHERE LOWER("place_name") = 'philadelphia'
    LIMIT 1
),                                                                      -- rectangular envelope
bbox AS (
    SELECT ST_XMIN(TO_GEOMETRY(geog)) AS min_lon,
           ST_XMAX(TO_GEOMETRY(geog)) AS max_lon,
           ST_YMIN(TO_GEOMETRY(geog)) AS min_lat,
           ST_YMAX(TO_GEOMETRY(geog)) AS max_lat
    FROM philly
),                                                                      -- candidate points using bbox & tag string search
amenity_pts AS (
    SELECT
        SEQ4()                                  AS id,                 -- lightweight unique id
        TO_GEOGRAPHY(p."geometry")              AS geom_g,
        ST_Y(TO_GEOGRAPHY(p."geometry"))        AS lat,
        ST_X(TO_GEOGRAPHY(p."geometry"))        AS lon
    FROM GEO_OPENSTREETMAP_CENSUS_PLACES.GEO_OPENSTREETMAP.PLANET_FEATURES_POINTS p
    JOIN bbox b
      ON  ST_X(TO_GEOGRAPHY(p."geometry")) BETWEEN b.min_lon - 0.01 AND b.max_lon + 0.01
      AND ST_Y(TO_GEOGRAPHY(p."geometry")) BETWEEN b.min_lat - 0.01 AND b.max_lat + 0.01
    JOIN philly ph
      ON ST_CONTAINS(ph.geog, TO_GEOGRAPHY(p."geometry"))              -- exact containment
    WHERE p."all_tags"::string ILIKE '%"amenity"%'
      AND (
            p."all_tags"::string ILIKE '%"library"%'            OR
            p."all_tags"::string ILIKE '%"place_of_worship"%'   OR
            p."all_tags"::string ILIKE '%"community_centre"%'
          )
),                                                                      -- pairwise distances only for close-by lats/lons
pairwise AS (
    SELECT
        ST_DISTANCE(a.geom_g, b.geom_g) AS dist_m
    FROM amenity_pts a
    JOIN amenity_pts b
      ON a.id < b.id
     AND ABS(a.lat - b.lat) <= 0.1      -- ~11 km latitude window
     AND ABS(a.lon - b.lon) <= 0.1      -- ~11 km longitude window
)
SELECT ROUND(MIN(dist_m), 4) AS shortest_distance_meters
FROM pairwise;