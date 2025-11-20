/* 1)  Build a list of qualified entertainers : ≤ 3 style strengths, and
      they must have styles ranked 1 and 2                                 */
WITH Qualified_Entertainers AS (
    SELECT 
        es."EntertainerID",
        MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) AS Style1,
        MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) AS Style2
    FROM "Entertainer_Styles" AS es
    GROUP BY es."EntertainerID"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) IS NOT NULL
),

/* 2)  Build a list of qualified customers : ≤ 3 musical preferences, and
      they must have preferences ranked 1 and 2                           */
Qualified_Customers AS (
    SELECT
        mp."CustomerID",
        MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) AS Pref1,
        MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) AS Pref2
    FROM "Musical_Preferences" AS mp
    GROUP BY mp."CustomerID"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) IS NOT NULL
)

/* 3)  Match entertainers and customers whose first two ranks correspond
      (either in the same order or reversed) and return required columns  */
SELECT DISTINCT
       e."EntStageName",
       c."CustLastName"
FROM Qualified_Entertainers  qe
JOIN "Entertainers"          e  ON e."EntertainerID" = qe."EntertainerID"
JOIN Qualified_Customers     qc ON (qe.Style1 = qc.Pref1 AND qe.Style2 = qc.Pref2)
                               OR (qe.Style1 = qc.Pref2 AND qe.Style2 = qc.Pref1)
JOIN "Customers"             c  ON c."CustomerID" = qc."CustomerID"
ORDER BY e."EntStageName", c."CustLastName";