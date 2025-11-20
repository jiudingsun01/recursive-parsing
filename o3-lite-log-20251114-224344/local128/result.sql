WITH EligibleGames AS (
    -- games the bowler won with a handicap score ≤ 190
    SELECT
        bs.BowlerID,
        bs.MatchID,
        bs.GameNumber,
        bs.HandiCapScore,
        t.TourneyDate,
        t.TourneyLocation
    FROM Bowler_Scores       AS bs
    JOIN Tourney_Matches     AS tm ON bs.MatchID = tm.MatchID
    JOIN Tournaments         AS t  ON tm.TourneyID = t.TourneyID
    WHERE
        bs.WonGame = 1
        AND bs.HandiCapScore <= 190
        AND t.TourneyLocation IN ('Thunderbird Lanes', 'Totem Lanes', 'Bolero Lanes')
),
BowlersAtAllThree AS (
    -- bowlers who have such wins at ALL THREE required venues
    SELECT BowlerID
    FROM EligibleGames
    GROUP BY BowlerID
    HAVING COUNT(DISTINCT TourneyLocation) = 3
)
SELECT
    eg.BowlerID,
    b.BowlerFirstName,
    b.BowlerLastName,
    eg.MatchID,
    eg.GameNumber,
    eg.HandiCapScore,
    eg.TourneyDate,
    eg.TourneyLocation
FROM EligibleGames       AS eg
JOIN BowlersAtAllThree   AS ba3 ON eg.BowlerID = ba3.BowlerID
JOIN Bowlers             AS b   ON eg.BowlerID = b.BowlerID
ORDER BY
    eg.BowlerID,
    eg.TourneyDate,
    eg.MatchID,
    eg.GameNumber;