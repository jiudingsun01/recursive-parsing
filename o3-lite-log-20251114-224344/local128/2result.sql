/*  Bowlers who have won games with a handicap score ≤ 190
    at ALL THREE requested venues and the details of those wins  */

SELECT
        b."BowlerID",
        b."BowlerFirstName",
        b."BowlerLastName",
        bs."MatchID",
        bs."GameNumber",
        bs."HandiCapScore",
        t."TourneyDate",
        t."TourneyLocation"
FROM        "Bowler_Scores"     AS bs
JOIN        "Tourney_Matches"   AS tm ON tm."MatchID"   = bs."MatchID"
JOIN        "Tournaments"       AS t  ON t."TourneyID"  = tm."TourneyID"
JOIN        "Bowlers"           AS b  ON b."BowlerID"   = bs."BowlerID"
WHERE       bs."WonGame" = 1
        AND bs."HandiCapScore" <= 190
        AND t."TourneyLocation" IN ('Thunderbird Lanes',
                                    'Totem Lanes',
                                    'Bolero Lanes')
        /* keep only bowlers that meet the condition at all 3 venues */
        AND bs."BowlerID" IN (
                SELECT  q."BowlerID"
                FROM   (
                        SELECT  bs2."BowlerID",
                                t2."TourneyLocation"
                        FROM    "Bowler_Scores"   AS bs2
                        JOIN    "Tourney_Matches" AS tm2 ON tm2."MatchID"  = bs2."MatchID"
                        JOIN    "Tournaments"     AS t2  ON t2."TourneyID" = tm2."TourneyID"
                        WHERE   bs2."WonGame" = 1
                            AND bs2."HandiCapScore" <= 190
                            AND t2."TourneyLocation" IN ('Thunderbird Lanes',
                                                         'Totem Lanes',
                                                         'Bolero Lanes')
                        GROUP BY bs2."BowlerID",
                                 t2."TourneyLocation"
                     ) q
                GROUP BY q."BowlerID"
                HAVING COUNT(DISTINCT q."TourneyLocation") = 3
        )
ORDER BY    b."BowlerLastName",
            b."BowlerFirstName",
            t."TourneyDate",
            bs."GameNumber";