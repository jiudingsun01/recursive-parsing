WITH batsman_runs AS (
    /* total runs by every batsman in every season */
    SELECT  m.season_id,
            bbb.striker           AS player_id,
            SUM(bs.runs_scored)   AS total_runs
    FROM          batsman_scored bs
    JOIN ball_by_ball bbb
         ON  bs.match_id   = bbb.match_id
         AND bs.over_id    = bbb.over_id
         AND bs.ball_id    = bbb.ball_id
         AND bs.innings_no = bbb.innings_no
    JOIN "match" m
         ON  bs.match_id = m.match_id
    GROUP BY m.season_id, bbb.striker
),
batsman_rank AS (
    /* rank batsmen in every season (runs ↓, player_id ↑) */
    SELECT  season_id,
            player_id,
            total_runs,
            ROW_NUMBER() OVER (
                 PARTITION BY season_id
                 ORDER BY total_runs DESC, player_id ASC
            ) AS pos
    FROM batsman_runs
),
top_batsmen AS (
    /* keep only top-3 batsmen per season */
    SELECT  season_id,
            pos                    AS position,
            player_id              AS batsman_id,
            total_runs             AS batsman_runs
    FROM batsman_rank
    WHERE pos <= 3
),
bowler_wkts AS (
    /* wickets for every bowler in every season 
       (excluding run out, hit wicket, retired hurt) */
    SELECT  m.season_id,
            bbb.bowler            AS player_id,
            COUNT(*)              AS total_wkts
    FROM          wicket_taken wt
    JOIN ball_by_ball bbb
         ON  wt.match_id   = bbb.match_id
         AND wt.over_id    = bbb.over_id
         AND wt.ball_id    = bbb.ball_id
         AND wt.innings_no = bbb.innings_no
    JOIN "match" m
         ON  wt.match_id = m.match_id
    WHERE LOWER(wt.kind_out) NOT IN ('run out','hit wicket','retired hurt')
    GROUP BY m.season_id, bbb.bowler
),
bowler_rank AS (
    /* rank bowlers in every season (wickets ↓, player_id ↑) */
    SELECT  season_id,
            player_id,
            total_wkts,
            ROW_NUMBER() OVER (
                 PARTITION BY season_id
                 ORDER BY total_wkts DESC, player_id ASC
            ) AS pos
    FROM bowler_wkts
),
top_bowlers AS (
    /* keep only top-3 bowlers per season */
    SELECT  season_id,
            pos                   AS position,
            player_id             AS bowler_id,
            total_wkts            AS bowler_wkts
    FROM bowler_rank
    WHERE pos <= 3
)
SELECT  b.season_id,
        b.position,
        b.batsman_id,
        b.batsman_runs,
        w.bowler_id,
        w.bowler_wkts
FROM        top_batsmen b
JOIN        top_bowlers w
      ON    b.season_id = w.season_id
      AND   b.position  = w.position
ORDER BY b.season_id, b.position;