WITH delivery AS (
    /* every ball a bowler delivered */
    SELECT  b."bowler",
            b."match_id",
            b."over_id",
            b."ball_id",
            b."innings_no",
            COALESCE(bs."runs_scored",0)               AS runs_off_bat,
            /* count only legal balls (no wides / no-balls) */
            CASE 
                 WHEN er."extra_type" IN ('wides','noballs') THEN 0
                 ELSE 1
            END                                         AS legal_ball
    FROM   ball_by_ball            AS b
    LEFT JOIN batsman_scored       AS bs
           ON  bs."match_id"   = b."match_id"
           AND bs."over_id"    = b."over_id"
           AND bs."ball_id"    = b."ball_id"
           AND bs."innings_no" = b."innings_no"
    LEFT JOIN extra_runs           AS er
           ON  er."match_id"   = b."match_id"
           AND er."over_id"    = b."over_id"
           AND er."ball_id"    = b."ball_id"
           AND er."innings_no" = b."innings_no"
),
wickets AS (
    /* wickets that are attributed to the bowler */
    SELECT  b."bowler",
            w."match_id"
    FROM    wicket_taken  AS w
    JOIN    ball_by_ball  AS b
           ON  b."match_id"   = w."match_id"
           AND b."over_id"    = w."over_id"
           AND b."ball_id"    = w."ball_id"
           AND b."innings_no" = w."innings_no"
    WHERE   w."kind_out" NOT IN ('run out','retired hurt','obstructed the field')
),
bowler_overall AS (
    /* aggregate career figures for every bowler */
    SELECT  d."bowler",
            SUM(d.runs_off_bat)                       AS runs_conceded,
            SUM(d.legal_ball)                         AS legal_balls,
            COUNT(w."match_id")                       AS wickets
    FROM    delivery  AS d
    LEFT JOIN wickets AS w
           ON w."bowler"   = d."bowler"
          AND w."match_id" = d."match_id"
    GROUP BY d."bowler"
),
bowler_match AS (
    /* figures per bowler per match – needed for “best bowling” */
    SELECT  d."bowler",
            d."match_id",
            SUM(d.runs_off_bat)                       AS runs_conceded,
            COUNT(w."match_id")                       AS wickets
    FROM    delivery  AS d
    LEFT JOIN wickets AS w
           ON w."bowler"   = d."bowler"
          AND w."match_id" = d."match_id"
    GROUP BY d."bowler", d."match_id"
),
best_performance AS (
    /* pick, for every bowler, the match with most wickets then least runs */
    SELECT  bm."bowler",
            bm."wickets",
            bm."runs_conceded"
    FROM   (
            SELECT  bm.*,
                    ROW_NUMBER() OVER (
                       PARTITION BY bm."bowler"
                       ORDER BY bm."wickets" DESC, bm."runs_conceded" ASC
                    ) AS rn
            FROM    bowler_match bm
           ) bm
    WHERE  bm.rn = 1
)
SELECT  p."player_name",
        bo."wickets"                                   AS total_wickets,
        ROUND(1.0*bo."runs_conceded" / (bo."legal_balls"/6.0), 4) AS economy_rate,
        CASE 
             WHEN bo."wickets" = 0 THEN NULL
             ELSE ROUND(1.0*bo."legal_balls" / bo."wickets", 4)
        END                                            AS strike_rate,
        printf('%d-%d', bp."wickets", bp."runs_conceded")        AS best_bowling
FROM    bowler_overall AS bo
JOIN    player          AS p  ON p."player_id" = bo."bowler"
LEFT JOIN best_performance AS bp ON bp."bowler" = bo."bowler"
ORDER BY total_wickets DESC, economy_rate ASC, p."player_name";