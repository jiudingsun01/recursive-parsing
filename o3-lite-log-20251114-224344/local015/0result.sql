WITH mc_parties AS (      -- motorcyclist parties only
    SELECT
        case_id,
        LOWER(COALESCE(party_safety_equipment_1,'')) AS eq1,
        LOWER(COALESCE(party_safety_equipment_2,'')) AS eq2
    FROM parties
    WHERE LOWER(statewide_vehicle_type) LIKE '%motorcycle%'
),

-- Determine, per motorcyclist party, whether a helmet was worn
party_helmet_flag AS (
    SELECT
        case_id,
        CASE
            WHEN (eq1 LIKE '%helmet%' AND eq1 NOT LIKE '%not%')
              OR (eq2 LIKE '%helmet%' AND eq2 NOT LIKE '%not%')
            THEN 1        -- helmet worn
            ELSE 0        -- helmet NOT worn
        END AS wearing_helmet
    FROM mc_parties
),

-- Collapse to one record per collision: if ANY motorcyclist in the crash
-- did NOT wear a helmet, classify the whole collision as “no_helmet”;
-- otherwise classify it as “helmet”.
collision_helmet_status AS (
    SELECT
        case_id,
        CASE
            WHEN SUM(CASE WHEN wearing_helmet = 0 THEN 1 ELSE 0 END) > 0
                 THEN 'no_helmet'
            ELSE 'helmet'
        END AS helmet_usage
    FROM party_helmet_flag
    GROUP BY case_id
),

-- Join with collisions table, keeping only motorcycle crashes
mc_collisions AS (
    SELECT
        c.case_id,
        COALESCE(c.motorcyclist_killed_count,0) AS killed,
        chs.helmet_usage
    FROM collisions            AS c
    JOIN collision_helmet_status AS chs
      ON c.case_id = chs.case_id
    WHERE c.motorcycle_collision = 1        -- motorcycle crashes only
),

-- Aggregate totals needed for the fatality‐rate calculation
totals AS (
    SELECT
        helmet_usage,
        COUNT(*)                       AS total_collisions,
        SUM(killed)                    AS total_killed
    FROM mc_collisions
    GROUP BY helmet_usage
)

-- Final fatality rates (percent of collisions that produced a killed motorcyclist)
SELECT
    helmet_usage,
    ROUND( (total_killed * 100.0) / NULLIF(total_collisions,0), 4 ) 
        AS fatality_rate_percentage
FROM totals;