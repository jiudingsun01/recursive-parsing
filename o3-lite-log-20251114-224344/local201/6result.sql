WITH RECURSIVE
-- 1. keep words 4-5 chars long that start with lowercase 'r'
input AS (
    SELECT words
    FROM word_list
    WHERE length(words) BETWEEN 4 AND 5
      AND substr(words,1,1) = 'r'
),

-- 2. split each word into its characters
chars(word, pos, ch) AS (
    SELECT words, 1, substr(words,1,1)
    FROM input
    UNION ALL
    SELECT word,
           pos + 1,
           substr(word, pos + 1, 1)
    FROM chars
    WHERE pos + 1 <= length(word)
),

-- 3. build a canonical “signature” = sorted letters of the word
signatures AS (
    SELECT i.words AS word,
           (SELECT group_concat(c.ch, '')
              FROM (SELECT ch
                      FROM chars
                     WHERE word = i.words
                     ORDER BY ch) AS c) AS signature
    FROM input i
),

-- 4. count other words sharing the same signature (i.e., anagrams)
anagrams AS (
    SELECT s1.word,
           COUNT(s2.word) AS anagram_count
    FROM signatures s1
    JOIN signatures s2
      ON s1.signature = s2.signature
     AND s1.word <> s2.word          -- exclude the word itself
    GROUP BY s1.word
)

-- 5. return the first 10 such words (alphabetically) with their counts
SELECT word AS word,
       anagram_count
FROM anagrams
WHERE anagram_count > 0
ORDER BY word
LIMIT 10;