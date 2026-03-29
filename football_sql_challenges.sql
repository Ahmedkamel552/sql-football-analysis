-- ============================================
-- Football SQL Challenges -- Transfermarkt Dataset
-- Author: Ahmed Kamel
-- Dataset: Football Data from Transfermarkt (Kaggle)
-- Tool: SQL Server Management Studio (SSMS)
-- ============================================


-- ============================================
-- CHALLENGE 1: Players at Spanish Clubs
-- Skill: Basic JOIN + Filter + NULL handling
-- ============================================
SELECT 
    p.name,
    p.position,
    p.market_value_in_eur
FROM players p
JOIN clubs c ON p.current_club_id = c.club_id
WHERE c.domestic_competition_id = 'ES1'
    AND p.market_value_in_eur IS NOT NULL
ORDER BY p.market_value_in_eur DESC;


-- ============================================
-- CHALLENGE 2: Clubs With More Than 20 Players
-- Skill: Aggregation + GROUP BY + HAVING
-- ============================================
SELECT 
    c.name, 
    COUNT(p.player_id) AS total_number_of_players
FROM clubs c
JOIN players p ON c.club_id = p.current_club_id
GROUP BY c.name
HAVING COUNT(p.player_id) > 20
ORDER BY COUNT(p.player_id) DESC;


-- ============================================
-- CHALLENGE 3: Top 5 Players by Appearances
-- Skill: 3-table JOIN + COUNT + TOP
-- ============================================
SELECT TOP (5) 
    p.name,
    c.name AS club_name,
    COUNT(a.game_id) AS total_number_of_appearances
FROM players p
JOIN appearances a ON a.player_id = p.player_id
JOIN clubs c ON p.current_club_id = c.club_id
WHERE p.current_club_id IS NOT NULL
GROUP BY p.name, c.name
ORDER BY COUNT(a.game_id) DESC;


-- ============================================
-- CHALLENGE 4: Top 3 Clubs by Squad Size Per Competition
-- Skill: Window function RANK() + PARTITION BY + CTE
-- ============================================
WITH RankedClubs AS (
    SELECT 
        comp.name AS competition_name,
        c.name AS club_name,
        COUNT(p.player_id) AS total_players,
        RANK() OVER (
            PARTITION BY comp.name 
            ORDER BY COUNT(p.player_id) DESC
        ) AS ranking
    FROM competitions comp
    JOIN clubs c ON c.domestic_competition_id = comp.competition_id
    JOIN players p ON p.current_club_domestic_competition_id = comp.competition_id
    GROUP BY comp.name, c.name
)
SELECT *
FROM RankedClubs
WHERE ranking <= 3
ORDER BY competition_name, ranking;


-- ============================================
-- CHALLENGE 5: Players Who Scored + Opponent Club
-- Skill: 4-table JOIN + SUM + CASE WHEN + HAVING
-- ============================================
SELECT 
    p.name,
    g.date,
    c.name AS opponent_club,
    SUM(a.goals) AS total_goals
FROM appearances a
JOIN games g ON g.game_id = a.game_id
JOIN players p ON a.player_id = p.player_id
JOIN clubs c ON c.club_id = CASE 
    WHEN g.home_club_id = a.player_club_id THEN g.away_club_id
    ELSE g.home_club_id
END
GROUP BY p.name, g.date, c.name
HAVING SUM(a.goals) >= 1
ORDER BY g.date DESC;


-- ============================================
-- CHALLENGE 6: Player Value vs Position Average
-- Skill: AVG() OVER + PARTITION BY + Arithmetic
-- ============================================
SELECT 
    p.name,
    p.position,
    p.market_value_in_eur,
    AVG(p.market_value_in_eur) OVER (
        PARTITION BY p.position
    ) AS avg_position_value,
    p.market_value_in_eur - AVG(p.market_value_in_eur) OVER (
        PARTITION BY p.position
    ) AS difference
FROM players p
WHERE p.market_value_in_eur IS NOT NULL
ORDER BY difference DESC;


-- ============================================
-- CHALLENGE 7: Top 3 Countries by Transfer Activity
-- Skill: CTE + Aggregation + JOIN + RANK
-- ============================================
WITH TransfersByCountry AS (
    SELECT 
        c.country,
        COUNT(*) AS total_transfers
    FROM transfers t
    JOIN clubs c ON c.club_id = t.to_club_id
    GROUP BY c.country
)
SELECT TOP (3)
    country,
    total_transfers,
    RANK() OVER (ORDER BY total_transfers DESC) AS ranking
FROM TransfersByCountry
ORDER BY total_transfers DESC;


-- ============================================
-- CHALLENGE 8: Top Player Per Competition + Gap to 2nd
-- Skill: Double CTE + DENSE_RANK + Self JOIN
-- ============================================
WITH RankedPlayers AS (
    SELECT 
        p.market_value_in_eur,
        comp.name AS competition_name,
        p.position AS player_position,
        p.name AS player_name,
        DENSE_RANK() OVER (
            PARTITION BY comp.name 
            ORDER BY p.market_value_in_eur DESC
        ) AS ranking
    FROM players p
    JOIN competitions comp 
        ON comp.competition_id = p.current_club_domestic_competition_id
    WHERE p.market_value_in_eur IS NOT NULL
),
TopTwo AS (
    SELECT * FROM RankedPlayers WHERE ranking <= 2
)
SELECT 
    r1.competition_name,
    r1.player_name,
    r1.player_position,
    r1.market_value_in_eur AS top_market_value,
    r1.market_value_in_eur - r2.market_value_in_eur AS difference_to_2nd
FROM TopTwo r1
JOIN TopTwo r2 ON r1.competition_name = r2.competition_name
WHERE r1.ranking = 1 AND r2.ranking = 2
ORDER BY r1.market_value_in_eur DESC;