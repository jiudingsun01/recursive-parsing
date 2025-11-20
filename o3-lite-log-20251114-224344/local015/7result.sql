-- 1.  Identify all collisions that involved at least one motorcycle
WITH motorcycle_collisions AS (
    SELECT
        c.case_id,
        c.motorcyclist_killed_count
    FROM collisions AS c
    WHERE c.motorcycle_collision = 1        -- flag in collisions table
),

-- 2.  For every party that was a motorcyclist, decide whether a helmet
--     was worn or not (based on the two safety-equipment columns)
motorcycle_parties AS (
    SELECT
        p.case_id,
        /* helmet USED if the word “helmet” appears and the word “not” does NOT */
        CASE
            WHEN ( (p.party_safety_equipment_1 LIKE '%helmet%' AND p.party_safety_equipment_1 NOT LIKE '%not%')
                OR  (p.party_safety_equipment_2 LIKE '%helmet%' AND p.party_safety_equipment_2 NOT LIKE '%not%') )
            THEN 1 ELSE 0 END AS helmet_used,

        /* helmet NOT USED if “helmet” and “not” appear together */
        CASE
            WHEN ( (p.party_safety_equipment_1 LIKE '%helmet%' AND p.party_safety_equipment_1 LIKE '%not%')
                OR  (p.party_safety_equipment_2 LIKE '%helmet%' AND p.party_safety_equipment_2 LIKE '%not%') )
            THEN 1 ELSE 0 END AS helmet_not_used
    FROM parties AS p
    WHERE p.statewide_vehicle_type LIKE '%motorcycle%'
),

-- 3.  Combine helmet information for every motorcycle collision
collision_helmet_status AS (
    SELECT
        mc.case_id,
        mc.motorcyclist_killed_count,
        MAX(mp.helmet_used)      AS any_helmet_used,
        MAX(mp.helmet_not_used)  AS any_helmet_not_used
    FROM motorcycle_collisions AS mc
    LEFT JOIN motorcycle_parties AS mp
           ON mc.case_id = mp.case_id
    GROUP BY mc.case_id
),

-- 4.  Classify each collision:
--        • “no_helmet” if ANY motorcyclist had no helmet
--        • “helmet”    if at least one helmet was worn and none were un-helmeted
classified AS (
    SELECT
        case_id,
        motorcyclist_killed_count,
        CASE
            WHEN any_helmet_not_used = 1 THEN 'no_helmet'
            WHEN any_helmet_used     = 1 THEN 'helmet'
            ELSE 'unknown'
        END AS helmet_group
    FROM collision_helmet_status
    WHERE (any_helmet_used = 1 OR any_helmet_not_used = 1)   -- drop “unknown”
)

-- 5.  Compute fatality-rate (%) for each helmet group
SELECT
    helmet_group                       AS helmet_usage,
    ROUND( SUM(motorcyclist_killed_count) * 100.0
           / COUNT(DISTINCT case_id), 4) AS fatality_rate_percentage
FROM classified
GROUP BY helmet_group;