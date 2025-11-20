WITH Eligible_Wins AS (
    /* 1.  Every win with handicap ≤ 190 at any of the three required venues */
    SELECT
        bs.BowlerID,
        bs.MatchID,
        bs.GameNumber,
        bs.HandiCapScore,
        t.TourneyDate,
        t.TourneyLocation
    FROM Bowler_Scores         AS bs
    JOIN Tourney_Matches       AS tm  ON tm.MatchID   = bs.MatchID
    JOIN Tournaments           AS t   ON t.TourneyID  = tm.TourneyID
    WHERE bs.WonGame = 1
      AND bs.HandiCapScore <= 190
      AND t.TourneyLocation IN ('Thunderbird Lanes',
                                'Totem Lanes',
                                'Bolero Lanes')
), Qualified_Bowlers AS (
    /* 2.  Bowlers who have at least one such win at EACH of the three venues */
    SELECT BowlerID
    FROM Eligible_Wins
    GROUP BY BowlerID
    HAVING COUNT(DISTINCT TourneyLocation) = 3      -- must have all three venues
)
SELECT
    e.BowlerID,
    b.BowlerFirstName,
    b.BowlerLastName,
    e.MatchID,
    e.GameNumber,
    e.HandiCapScore,
    e.TourneyDate,
    e.TourneyLocation
FROM Eligible_Wins     AS e
JOIN Qualified_Bowlers AS q  ON q.BowlerID = e.BowlerID
JOIN Bowlers           AS b  ON b.BowlerID = e.BowlerID
ORDER BY e.BowlerID,
         e.TourneyDate,
         e.MatchID,
         e.GameNumber;