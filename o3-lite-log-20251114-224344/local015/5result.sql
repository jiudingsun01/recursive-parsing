WITH motorcycle_collisions AS (
    -- all collisions that involve a motorcycle
    SELECT
        c.case_id,
        COALESCE(c.motorcyclist_killed_count, 0) AS motorcyclist_killed_count
    FROM collisions AS c
    WHERE c.motorcycle_collision = 1
),
motorcycle_parties AS (
    -- party records for the motorcycle-involved collisions
    SELECT
        p.case_id,
        MAX(
            CASE
                /* a helmet *worn* record (contains the word helmet but not the word not) */
                WHEN (
                       (LOWER(COALESCE(p.party_safety_equipment_1, '')) LIKE '%helmet%' 
                        AND LOWER(COALESCE(p.party_safety_equipment_1, '')) NOT LIKE '%not%')
                    OR (LOWER(COALESCE(p.party_safety_equipment_2, '')) LIKE '%helmet%' 
                        AND LOWER(COALESCE(p.party_safety_equipment_2, '')) NOT LIKE '%not%')
                )
                THEN 1 ELSE 0
            END
        ) AS helmet_used_flag,
        MAX(
            CASE
                /* a helmet *not used* record (contains both helmet and not) */
                WHEN (
                       (LOWER(COALESCE(p.party_safety_equipment_1, '')) LIKE '%helmet%' 
                        AND LOWER(COALESCE(p.party_safety_equipment_1, '')) LIKE '%not%')
                    OR (LOWER(COALESCE(p.party_safety_equipment_2, '')) LIKE '%helmet%' 
                        AND LOWER(COALESCE(p.party_safety_equipment_2, '')) LIKE '%not%')
                )
                THEN 1 ELSE 0
            END
        ) AS helmet_not_used_flag
    FROM parties AS p
    /* keep only motorcycle riders/passengers */
    WHERE LOWER(COALESCE(p.statewide_vehicle_type, '')) LIKE '%motorcycle%'
    GROUP BY p.case_id
),
collision_helmet_status AS (
    -- determine overall helmet status for each collision
    SELECT
        mc.case_id,
        mc.motorcyclist_killed_count,
        CASE
            WHEN mp.helmet_not_used_flag = 1                              THEN 'no_helmet'
            WHEN mp.helmet_used_flag = 1 AND mp.helmet_not_used_flag = 0  THEN 'helmet'
            ELSE 'unknown'
        END AS helmet_status
    FROM motorcycle_collisions AS mc
    LEFT JOIN motorcycle_parties AS mp
           ON mc.case_id = mp.case_id
)
SELECT
    helmet_status        AS helmet_usage,
    ROUND(100.0 * SUM(motorcyclist_killed_count) / COUNT(DISTINCT case_id), 4)
                         AS fatality_rate_percentage
FROM collision_helmet_status
WHERE helmet_status IN ('helmet', 'no_helmet')   -- keep only clear helmet info
GROUP BY helmet_status
ORDER BY helmet_usage;