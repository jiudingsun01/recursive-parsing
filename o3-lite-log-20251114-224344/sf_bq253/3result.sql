/*  Return the name of the (named, non-wikidata) relation that overlaps
    the area of the multipolygon tagged wikidata=Q1095 and that contains
    the largest number of member features carrying a wikidata tag.       */

WITH target_poly AS (                       -- the unique multipolygon with wikidata = 'Q1095'
    SELECT TO_GEOGRAPHY("geometry") AS geom
    FROM   GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES
    WHERE  "feature_type" = 'multipolygons'
           AND "geometry" IS NOT NULL
           AND "all_tags"::STRING ILIKE '%"key":"wikidata"%value":"Q1095"%'
    LIMIT 1
),

bbox AS (                                   -- bounding rectangle of that polygon
    SELECT ST_ENVELOPE(geom) AS env FROM target_poly
),

-- candidate relations: intersect bbox, possess a name, and do NOT have their own wikidata tag
candidate_relations AS (
    SELECT
        r."id"                   AS rel_id,
        r."all_tags"             AS tags,
        TO_GEOGRAPHY(r."geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS r
    JOIN bbox b
         ON ST_INTERSECTS(b.env , TO_GEOGRAPHY(r."geometry"))
    WHERE r."geometry" IS NOT NULL
          AND r."all_tags"::STRING ILIKE '%"key":"name"%'            -- has a name
          AND r."all_tags"::STRING NOT ILIKE '%"key":"wikidata"%'    -- but no wikidata tag
),

-- extract relation names (keep one per relation)
relation_names AS (
    SELECT
        cr.rel_id,
        MAX( CASE WHEN t.value:"key" = 'name'
                  THEN t.value:"value" END )::STRING  AS rel_name
    FROM candidate_relations        cr,
         LATERAL FLATTEN(INPUT => cr.tags) t
    GROUP BY cr.rel_id
    HAVING rel_name IS NOT NULL
),

-- features (ways or relations) inside bbox that carry a wikidata tag
features_wikidata AS (
    SELECT DISTINCT
        COALESCE("osm_way_id", "osm_id")::NUMBER AS feat_id
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf
    JOIN bbox b
         ON ST_INTERSECTS(b.env , TO_GEOGRAPHY(pf."geometry"))
    WHERE pf."geometry" IS NOT NULL
          AND pf."all_tags"::STRING ILIKE '%"key":"wikidata"%'
),

-- explode members of each candidate relation and count how many have wikidata
relation_counts AS (
    SELECT
        rn.rel_name,
        COUNT(DISTINCT m.value:"id"::NUMBER) AS wikidata_feature_cnt
    FROM relation_names           rn
    JOIN GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS pr
         ON pr."id" = rn.rel_id
         ,LATERAL FLATTEN(INPUT => pr."members") m
    JOIN features_wikidata fw
         ON fw.feat_id = m.value:"id"::NUMBER   -- match member id to wikidata feature id
    WHERE m.value:"type" IN ('w','r')           -- consider ways or relations only
    GROUP BY rn.rel_name
    ORDER BY wikidata_feature_cnt DESC
    LIMIT 1
)

SELECT rel_name
FROM   relation_counts;