WITH motorcycle_parties AS (
    /* All parties riding motorcycles, with a flag for helmet use            */
    SELECT
        case_id,
        CASE
            /* “helmet …” mentioned and NOT “… not used”  ⇒ helmet was worn  */
            WHEN (LOWER("party_safety_equipment_1") LIKE '%helmet%'
                  AND LOWER("party_safety_equipment_1") NOT LIKE '%not used%')
              OR (LOWER("party_safety_equipment_2") LIKE '%helmet%'
                  AND LOWER("party_safety_equipment_2") NOT LIKE '%not used%')
            THEN 1        /* helmet worn */
            ELSE 0        /* helmet NOT worn (or no helmet info) */
        END AS helmet_used
    FROM parties
    WHERE LOWER(statewide_vehicle_type) LIKE '%motorcycle%'
),
party_helmet_by_collision AS (
    /* For every collision, did ANY motorcyclist wear a helmet?              */
    SELECT
        case_id,
        MAX(helmet_used) AS any_helmet_used          -- 1 = at least one wore helmet
    FROM motorcycle_parties
    GROUP BY case_id
),
collision_helmet_cat AS (
    /* Keep only motorcycle collisions and give them a helmet category       */
    SELECT
        c.case_id,
        CASE
            WHEN ph.any_helmet_used = 1 THEN 'helmet_worn'
            ELSE 'no_helmet'
        END                         AS helmet_group,
        COALESCE(c.motorcyclist_killed_count, 0) AS killed
    FROM collisions AS c
    JOIN party_helmet_by_collision AS ph
          ON ph.case_id = c.case_id
    WHERE c.motorcycle_collision = 1                -- only motorcycle crashes
)
SELECT
    helmet_group                                              AS helmet_usage,
    SUM(killed)                             AS total_motorcyclist_fatalities,
    COUNT(*)                                AS total_motorcycle_collisions,
    ROUND( CAST(SUM(killed) AS FLOAT) / COUNT(*) * 100 , 4 )  AS fatality_rate_percent
FROM collision_helmet_cat
GROUP BY helmet_group;