WITH EnglishCompleted AS (
    /* 1.  Students who completed English courses (ClassStatus = 2)   */
    SELECT  ss.StudentID,
            st.StudLastName      AS LastName,
            ss.Grade
    FROM    Student_Schedules    ss
    JOIN    Classes              c   ON c."ClassID"   = ss."ClassID"
    JOIN    Subjects             su  ON su."SubjectID"= c."SubjectID"
    JOIN    Students             st  ON st."StudentID"= ss."StudentID"
    WHERE   ss."ClassStatus" = 2          -- completed courses
      AND   su."CategoryID"   = 'ENG'     -- English courses
),
Totals AS (
    /* 2.  Total number of completed-English grade records           */
    SELECT COUNT(*) AS total_cnt
    FROM   EnglishCompleted
),
Ranked AS (
    /* 3.  Rank each grade (1 = highest grade)                       */
    SELECT  ec.LastName,
            ec.Grade,
            ( SELECT COUNT(*)
              FROM   EnglishCompleted ec2
              WHERE  ec2.Grade >= ec.Grade
            )                 AS rank_pos,
            t.total_cnt       AS total_cnt
    FROM    EnglishCompleted ec
    CROSS JOIN Totals        t
)
SELECT  LastName,
        CASE
            WHEN 1.0*rank_pos/total_cnt <= 0.20 THEN 'First'
            WHEN 1.0*rank_pos/total_cnt <= 0.40 THEN 'Second'
            WHEN 1.0*rank_pos/total_cnt <= 0.60 THEN 'Third'
            WHEN 1.0*rank_pos/total_cnt <= 0.80 THEN 'Fourth'
            ELSE                                   'Fifth'
        END AS Quintile
FROM    Ranked
ORDER BY CASE
            WHEN 1.0*rank_pos/total_cnt <= 0.20 THEN 1  -- First (best)
            WHEN 1.0*rank_pos/total_cnt <= 0.40 THEN 2  -- Second …
            WHEN 1.0*rank_pos/total_cnt <= 0.60 THEN 3
            WHEN 1.0*rank_pos/total_cnt <= 0.80 THEN 4
            ELSE                                   5
        END;