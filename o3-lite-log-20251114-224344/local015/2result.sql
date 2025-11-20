WITH motorcycle_parties AS (
    /* All parties who were on motorcycles */
    SELECT 
        p.case_id,
        p.party_number,
        /* categorize helmet use (yes/no) */
        CASE
            WHEN LOWER(COALESCE(p.party_safety_equipment_1, ''))  LIKE '%helmet%' 
                 AND LOWER(p.party_safety_equipment_1)            NOT LIKE '%not%'
              OR LOWER(COALESCE(p.party_safety_equipment_2, ''))  LIKE '%helmet%' 
                 AND LOWER(p.party_safety_equipment_2)            NOT LIKE '%not%'
            THEN 1                              /* helmet worn */
            WHEN LOWER(COALESCE(p.party_safety_equipment_1, ''))  LIKE '%helmet not%' 
              OR LOWER(COALESCE(p.party_safety_equipment_2, ''))  LIKE '%helmet not%'
            THEN 0                              /* helmet NOT worn */
            ELSE NULL                           /* unknown helmet usage */
        END AS helmet_worn
    FROM parties p
    WHERE LOWER(p.statewide_vehicle_type) LIKE '%motorcycle%'
),
motorcycle_collisions AS (
    /* pick collisions that involve at least one motorcycle party */
    SELECT DISTINCT c.case_id,
           c.motorcyclist_killed_count
    FROM collisions c
    JOIN motorcycle_parties mp
      ON mp.case_id = c.case_id
),
helmet_flagged_collisions AS (
    /* decide, for every collision, whether it’s in the helmet-worn group,
       the helmet-not-worn group, both, or neither.  We keep two Booleans. */
    SELECT
        mc.case_id,
        mc.motorcyclist_killed_count,
        MAX(CASE WHEN mp.helmet_worn = 1 THEN 1 ELSE 0 END) AS has_helmet,
        MAX(CASE WHEN mp.helmet_worn = 0 THEN 1 ELSE 0 END) AS no_helmet
    FROM motorcycle_collisions mc
    JOIN motorcycle_parties mp
      ON mp.case_id = mc.case_id
    GROUP BY mc.case_id
),
numbers AS (
    /* aggregate totals we need for both groups */
    SELECT
        SUM(CASE WHEN has_helmet = 1 THEN motorcyclist_killed_count ELSE 0 END) AS killed_with_helmet,
        COUNT(DISTINCT CASE WHEN has_helmet = 1 THEN case_id END)               AS collisions_with_helmet,
        SUM(CASE WHEN no_helmet  = 1 THEN motorcyclist_killed_count ELSE 0 END) AS killed_no_helmet,
        COUNT(DISTINCT CASE WHEN no_helmet  = 1 THEN case_id END)               AS collisions_no_helmet
    FROM helmet_flagged_collisions
)
SELECT
    ROUND(1.0 * killed_with_helmet / collisions_with_helmet * 100, 4) AS pct_fatal_with_helmet,
    ROUND(1.0 * killed_no_helmet  / collisions_no_helmet  * 100, 4) AS pct_fatal_no_helmet
FROM numbers;