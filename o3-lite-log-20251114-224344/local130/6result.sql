WITH english_completions AS (
    /* 1.  All completed English course records   */
    SELECT  ss.StudentID,
            s.StudLastName,
            ss.Grade
    FROM    "Student_Schedules"   ss
    JOIN    "Students"            s   ON s.StudentID   = ss.StudentID
    JOIN    "Classes"             c   ON c.ClassID     = ss.ClassID
    JOIN    "Subjects"            sub ON sub.SubjectID = c.SubjectID
    LEFT JOIN "Categories"        cat ON cat.CategoryID = sub.CategoryID
    WHERE   ss.ClassStatus = 2                         -- completed
      AND   ( sub.CategoryID = 'ENG'                   -- English courses
              OR cat.CategoryDescription = 'English' )
),
totals AS (
    /* 2.  Total number of completed-English rows (needed for quintile math) */
    SELECT COUNT(*) AS total_cnt FROM english_completions
),
ranked AS (
    /* 3.  Rank each record by how many grades are ≥ its own grade           */
    SELECT  ec.StudentID,
            ec.StudLastName,
            ec.Grade,
            (SELECT COUNT(*) 
               FROM english_completions ec2 
              WHERE ec2.Grade >= ec.Grade) AS rank_pos
    FROM    english_completions ec
)
SELECT  r.StudLastName,
        CASE
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.20 THEN 'First'
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.40 THEN 'Second'
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.60 THEN 'Third'
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.80 THEN 'Fourth'
            ELSE                                          'Fifth'
        END AS Quintile
FROM    ranked r
CROSS JOIN totals t
ORDER BY CASE
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.20 THEN 1
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.40 THEN 2
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.60 THEN 3
            WHEN 1.0 * r.rank_pos / t.total_cnt <= 0.80 THEN 4
            ELSE                                          5
         END;