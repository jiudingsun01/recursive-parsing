WITH races_with_pit AS (          -- 1. races that have pit-stop data
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
),

pos AS (                          -- 2. every driver’s position for those races
    SELECT
        lp.race_id,
        lp.driver_id,
        lp.lap,
        lp.position,
        lp.lap_type
    FROM lap_positions lp
    WHERE lp.race_id IN (SELECT race_id FROM races_with_pit)
),

overtake_events AS (               -- 3. driver A was NOT behind B on lap-1, but IS behind on lap
    SELECT
        c.race_id,
        c.lap,                           -- current lap
        c.driver_id      AS behind_driver,      -- driver now behind (lost position)
        o.driver_id      AS ahead_driver,       -- driver now ahead (gained position)
        c.lap_type       AS overtake_type       -- classify by the *current* lap type of the driver that lost
    FROM pos  c                                   -- current lap (lap = L)
    JOIN pos  p  ON  p.race_id = c.race_id        -- previous lap (lap = L-1) for same driver
               AND p.driver_id = c.driver_id
               AND p.lap = c.lap - 1
    JOIN pos  o  ON  o.race_id = c.race_id        -- other driver on current lap
               AND o.lap      = c.lap
               AND o.driver_id <> c.driver_id
    JOIN pos  op ON  op.race_id = c.race_id       -- same “other” driver on previous lap
               AND op.driver_id = o.driver_id
               AND op.lap = c.lap - 1
    WHERE p.position   <  op.position             -- behind_driver was AHEAD of other on lap-1
      AND c.position   >  o.position              -- …but is now BEHIND on current lap
)

SELECT
    overtake_type,
    COUNT(*) AS overtake_count
FROM overtake_events
GROUP BY overtake_type
ORDER BY overtake_count DESC;