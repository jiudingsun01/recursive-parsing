WITH Winning_Games AS (
    /* 1.  Every game a bowler actually WON with a handicap score ≤ 190
           at one of the three venues of interest                      */
    SELECT  bs.BowlerID,
            b.BowlerFirstName,
            b.BowlerLastName,
            bs.MatchID,
            bs.GameNumber,
            bs.HandiCapScore,
            t.TourneyDate,
            t.TourneyLocation
    FROM            Bowler_Scores      AS bs
    JOIN            Bowlers            AS b  ON b.BowlerID = bs.BowlerID
    JOIN            Tourney_Matches    AS tm ON tm.MatchID  = bs.MatchID
    JOIN            Tournaments        AS t  ON t.TourneyID = tm.TourneyID
    WHERE   bs.WonGame       = 1
      AND   bs.HandiCapScore <= 190
      AND   t.TourneyLocation IN ('Thunderbird Lanes',
                                  'Totem Lanes',
                                  'Bolero Lanes')
),
Qualified_Bowlers AS (
    /* 2.  Keep only those bowlers who have such a win
           in ALL THREE required locations                           */
    SELECT  BowlerID
    FROM    Winning_Games
    GROUP BY BowlerID
    HAVING  COUNT(DISTINCT TourneyLocation) = 3
)

-- 3.  Return the qualifying game records only
SELECT  wg.BowlerID,
        wg.BowlerFirstName,
        wg.BowlerLastName,
        wg.MatchID      AS MatchNumber,
        wg.GameNumber,
        wg.HandiCapScore,
        wg.TourneyDate,
        wg.TourneyLocation
FROM        Winning_Games     AS wg
INNER JOIN  Qualified_Bowlers AS qb  ON qb.BowlerID = wg.BowlerID
ORDER BY    wg.BowlerID,
            wg.TourneyLocation,
            wg.MatchID,
            wg.GameNumber;