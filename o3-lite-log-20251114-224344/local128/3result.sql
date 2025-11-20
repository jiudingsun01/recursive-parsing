WITH EligibleGames AS (
    /* games the bowler actually won with handicap ≤ 190 
       at the three venues we care about                       */
    SELECT
        bs.BowlerID,
        bs.MatchID,
        bs.GameNumber,
        bs.HandiCapScore,
        t.TourneyDate,
        t.TourneyLocation
    FROM Bowler_Scores      AS bs
    JOIN Tourney_Matches    AS tm ON tm.MatchID  = bs.MatchID
    JOIN Tournaments        AS t  ON t.TourneyID = tm.TourneyID
    WHERE bs.WonGame = 1
      AND bs.HandiCapScore <= 190
      AND t.TourneyLocation IN ('Thunderbird Lanes',
                                'Totem Lanes',
                                'Bolero Lanes')
),
QualifiedBowlers AS (
    /* bowlers who have at least one such game
       at EACH of the three required venues                    */
    SELECT BowlerID
    FROM   EligibleGames
    GROUP  BY BowlerID
    HAVING COUNT(DISTINCT TourneyLocation) = 3
)
SELECT
    b.BowlerID,
    b.BowlerFirstName,
    b.BowlerLastName,
    eg.MatchID,
    eg.GameNumber,
    eg.HandiCapScore,
    eg.TourneyDate,
    eg.TourneyLocation
FROM   EligibleGames  AS eg
JOIN   QualifiedBowlers AS qb ON qb.BowlerID = eg.BowlerID
JOIN   Bowlers        AS b  ON b.BowlerID   = eg.BowlerID
ORDER  BY b.BowlerID,
         eg.TourneyDate,
         eg.MatchID,
         eg.GameNumber;