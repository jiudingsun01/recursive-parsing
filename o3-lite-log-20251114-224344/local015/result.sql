WITH motorcycle_parties AS (
    /* 1.  Keep only motorcycle-involved parties and decide if that party was
           wearing a helmet (1) or not (0).                                   */
    SELECT DISTINCT
           p.case_id,
           CASE
               WHEN (
                       LOWER(p.party_safety_equipment_1) LIKE '%helmet%' 
                       AND LOWER(p.party_safety_equipment_1) NOT LIKE '%not%'
                    )
                 OR (
                       LOWER(p.party_safety_equipment_2) LIKE '%helmet%' 
                       AND LOWER(p.party_safety_equipment_2) NOT LIKE '%not%'
                    )
               THEN 1 ELSE 0
           END AS helmet_used
    FROM   parties p
    WHERE  LOWER(p.statewide_vehicle_type) LIKE '%motorcycle%'        -- only motorcyclists
), collision_helmet_flag AS (
    /* 2.  For every collision that involved at least one motorcyclist,
           decide whether ANY of the motorcyclists was wearing a helmet.
           If at least one motorcyclist in that crash wore a helmet, the
           whole collision is put in the “helmet” group; otherwise it is
           put in the “no_helmet” group.                                   */
    SELECT  c.case_id,
            COALESCE(c.motorcyclist_killed_count,0) AS motorcyclist_killed,
            CASE WHEN MAX(mp.helmet_used)=1 THEN 'helmet' ELSE 'no_helmet' END
            AS helmet_group
    FROM    collisions            AS c
    JOIN    motorcycle_parties    AS mp  ON mp.case_id = c.case_id
    GROUP BY c.case_id
)
/* 3.  Compute the fatality rate for each group:
       (total motorcyclist fatalities) / (number of collisions) * 100        */
SELECT  helmet_group,
        ROUND(
              SUM(motorcyclist_killed)*100.0 / COUNT(*)
             ,4)                        AS fatality_rate_percentage
FROM    collision_helmet_flag
GROUP BY helmet_group;