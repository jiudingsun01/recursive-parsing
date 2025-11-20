WITH helmet_info AS (
    /* identify, for every collision, whether ANY motor-cycle party
       had a helmet on or explicitly had no helmet on                */
    SELECT  p.case_id,
            MAX(
                CASE
                    /* helmet mentioned AND not an explicit “not used / not worn” */
                    WHEN LOWER(
                           COALESCE(p.party_safety_equipment_1,'') ||
                           ' ' ||
                           COALESCE(p.party_safety_equipment_2,'')
                         ) LIKE '%helmet%' 
                     AND LOWER(
                           COALESCE(p.party_safety_equipment_1,'') ||
                           ' ' ||
                           COALESCE(p.party_safety_equipment_2,'')
                         ) NOT LIKE '%not%'        THEN 1
                    ELSE 0
                END
            ) AS helmet_used,
            MAX(
                CASE
                    /* helmet mentioned together with “not used / not worn” */
                    WHEN LOWER(
                           COALESCE(p.party_safety_equipment_1,'') ||
                           ' ' ||
                           COALESCE(p.party_safety_equipment_2,'')
                         ) LIKE '%helmet%' 
                     AND LOWER(
                           COALESCE(p.party_safety_equipment_1,'') ||
                           ' ' ||
                           COALESCE(p.party_safety_equipment_2,'')
                         ) LIKE '%not%'           THEN 1
                    ELSE 0
                END
            ) AS helmet_not_used
    FROM    parties p
    WHERE   LOWER(p.statewide_vehicle_type) LIKE '%motorcycle%'
    GROUP BY p.case_id
),
motorcycle_collisions AS (
    /* all collisions that involve a motorcycle (according to collisions table) */
    SELECT  c.case_id,
            COALESCE(c.motorcyclist_killed_count,0) AS motorcyclist_killed_count
    FROM    collisions c
    WHERE   c.motorcycle_collision = 1
),
combined AS (
    SELECT  mc.case_id,
            mc.motorcyclist_killed_count,
            COALESCE(hi.helmet_used,0)      AS helmet_used,
            COALESCE(hi.helmet_not_used,0)  AS helmet_not_used
    FROM    motorcycle_collisions mc
    LEFT JOIN helmet_info hi
           ON mc.case_id = hi.case_id
),
grouped AS (
    /* classify each collision into one mutually-exclusive helmet group */
    SELECT
        CASE
            WHEN helmet_used = 1                           THEN 'helmet_used'
            WHEN helmet_used = 0 AND helmet_not_used = 1   THEN 'helmet_not_used'
            ELSE 'unknown'
        END                                               AS helmet_group,
        COUNT(*)                                          AS collisions,
        SUM(motorcyclist_killed_count)                    AS fatalities
    FROM   combined
    GROUP BY helmet_group
)
SELECT
    helmet_group,
    ROUND( (1.0 * fatalities) / collisions * 100, 4) AS fatality_rate_percent
FROM
    grouped
WHERE
    helmet_group IN ('helmet_used','helmet_not_used');