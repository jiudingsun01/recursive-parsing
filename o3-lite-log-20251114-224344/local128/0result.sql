WITH QualifiedBowlers AS (
    /* Find the bowlers who have at least one WIN with a handicap score ≤190
       at EACH of the three required locations */
    SELECT bs."BowlerID"
    FROM   "Bowler_Scores"  bs
           JOIN "Tourney_Matches" tm ON tm."MatchID"   = bs."MatchID"
           JOIN "Tournaments"      t  ON t."TourneyID" = tm."TourneyID"
    WHERE  bs."WonGame" = 1
      AND  bs."HandiCapScore" <= 190
      AND  t."TourneyLocation" IN ('Thunderbird Lanes',
                                   'Totem Lanes',
                                   'Bolero Lanes')
    GROUP BY bs."BowlerID"
    HAVING COUNT(DISTINCT t."TourneyLocation") = 3   -- must have all three venues
)

SELECT  b."BowlerID",
        b."BowlerFirstName",
        b."BowlerLastName",
        bs."MatchID",
        bs."GameNumber",
        bs."HandiCapScore",
        t."TourneyDate",
        t."TourneyLocation"
FROM    "Bowler_Scores"  bs
        JOIN QualifiedBowlers qb ON qb."BowlerID" = bs."BowlerID"
        JOIN "Bowlers"        b  ON b."BowlerID"  = bs."BowlerID"
        JOIN "Tourney_Matches" tm ON tm."MatchID" = bs."MatchID"
        JOIN "Tournaments"     t  ON t."TourneyID" = tm."TourneyID"
WHERE   bs."WonGame" = 1
  AND   bs."HandiCapScore" <= 190
  AND   t."TourneyLocation" IN ('Thunderbird Lanes',
                                'Totem Lanes',
                                'Bolero Lanes')
ORDER BY b."BowlerID",
         t."TourneyDate",
         bs."GameNumber";