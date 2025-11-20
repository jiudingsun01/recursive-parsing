WITH motorcycle_parties AS (
    SELECT
        case_id,
        LOWER(COALESCE(party_safety_equipment_1, '')) AS eq1,
        LOWER(COALESCE(party_safety_equipment_2, '')) AS eq2
    FROM parties
    WHERE LOWER(COALESCE(statewide_vehicle_type, '')) LIKE '%motorcycle%'
),

/* collisions where at least one motorcyclist was wearing a helmet */
helmet_worn_collisions AS (
    SELECT DISTINCT case_id
    FROM motorcycle_parties
    WHERE    (eq1 LIKE '%helmet%' AND eq1 NOT LIKE '%not%')
        OR   (eq2 LIKE '%helmet%' AND eq2 NOT LIKE '%not%')
),

/* collisions where at least one motorcyclist was NOT wearing a helmet */
helmet_not_worn_collisions AS (
    SELECT DISTINCT case_id
    FROM motorcycle_parties
    WHERE    eq1 LIKE '%helmet%not%'
        OR   eq2 LIKE '%helmet%not%'
),

/* aggregate fatalities and collision counts for helmet-worn group */
helmet_worn_stats AS (
    SELECT
        'helmet_worn' AS group_label,
        SUM(COALESCE(c.motorcyclist_killed_count, 0))      AS fatalities,
        COUNT(DISTINCT c.case_id)                          AS collisions
    FROM collisions c
    JOIN helmet_worn_collisions h ON c.case_id = h.case_id
),

/* aggregate fatalities and collision counts for helmet-not-worn group */
helmet_not_worn_stats AS (
    SELECT
        'helmet_not_worn' AS group_label,
        SUM(COALESCE(c.motorcyclist_killed_count, 0))      AS fatalities,
        COUNT(DISTINCT c.case_id)                          AS collisions
    FROM collisions c
    JOIN helmet_not_worn_collisions h ON c.case_id = h.case_id
),

/* combine and compute fatality rates */
combined AS (
    SELECT
        group_label,
        fatalities,
        collisions,
        ROUND( (fatalities * 100.0) / NULLIF(collisions,0), 4) AS fatality_rate_percentage
    FROM (
        SELECT * FROM helmet_worn_stats
        UNION ALL
        SELECT * FROM helmet_not_worn_stats
    )
)

SELECT
    group_label,
    fatality_rate_percentage
FROM combined;