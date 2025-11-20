WITH RECURSIVE
-- break every word into one row per character, keeping position
chars(word, pos, ch) AS (
    SELECT words, 1, substr(words,1,1)
    FROM word_list
    UNION ALL
    SELECT word,
           pos + 1,
           substr(word, pos + 1, 1)
    FROM chars
    WHERE pos + 1 <= length(word)
),
-- build a sorted-letters “signature” for every word
signatures AS (
    SELECT word,
           length(word)                                  AS len,
           group_concat(ch, '')                          AS signature
    FROM (
        SELECT word, ch
        FROM chars
        ORDER BY word, ch            -- sorts characters inside each word
    )
    GROUP BY word
),
-- keep only signatures that appear in at least 2 different words
sig_groups AS (
    SELECT signature, len, COUNT(*) AS grp_cnt
    FROM signatures
    GROUP BY signature, len
    HAVING COUNT(*) > 1
),
-- words that satisfy all conditions
eligible AS (
    SELECT s.word,
           sg.grp_cnt - 1 AS anagram_count              -- exclude the word itself
    FROM signatures s
    JOIN sig_groups sg
      ON s.signature = sg.signature
     AND s.len        = sg.len
    WHERE s.len BETWEEN 4 AND 5
      AND substr(s.word,1,1) = 'r'                      -- starts with 'r'
)
SELECT word,
       anagram_count
FROM   eligible
ORDER BY word
LIMIT 10;