-- ============================================================
-- IPL DATA ANALYSIS PROJECT — COMPLETE SQL SCRIPT
-- Dataset: IPL All Matches 2008–2025 (Kaggle)
-- Author: [Your Name]
-- ============================================================


-- ============================================================
-- SECTION 1: CREATE TABLE
-- ============================================================

CREATE TABLE ipl_matches (
    team1           VARCHAR(100),
    team2           VARCHAR(100),
    match_date      DATE,
    toss_winner     VARCHAR(100),
    toss_decision   VARCHAR(10),
    winner          VARCHAR(100),
    player_of_match VARCHAR(100),
    venue           VARCHAR(200),
    city            VARCHAR(100),
    season          INT,
    match_number    INT,
    match_type      VARCHAR(50),
    result          VARCHAR(50),
    result_margin   INT,
    target_runs     INT,
    target_overs    DECIMAL(4,1),
    super_over      CHAR(1)
);

-- After creating the table, import your CSV using:
-- PostgreSQL: COPY ipl_matches FROM '/path/to/ipl.csv' CSV HEADER;
-- MySQL:      LOAD DATA INFILE '/path/to/ipl.csv' INTO TABLE ipl_matches FIELDS TERMINATED BY ',' ...;


-- ============================================================
-- SECTION 2: DATA CLEANING
-- ============================================================

-- 2.1 Check for NULL values in key columns
SELECT
    COUNT(*) - COUNT(winner)          AS null_winners,
    COUNT(*) - COUNT(player_of_match) AS null_potm,
    COUNT(*) - COUNT(city)            AS null_city,
    COUNT(*) - COUNT(result_margin)   AS null_margin,
    COUNT(*) - COUNT(toss_decision)   AS null_toss_decision
FROM ipl_matches;

-- 2.2 Check for duplicates
SELECT team1, team2, match_date, match_number, season, COUNT(*) AS cnt
FROM ipl_matches
GROUP BY team1, team2, match_date, match_number, season
HAVING COUNT(*) > 1;

-- 2.3 Standardise team names — team1 column
UPDATE ipl_matches
SET team1 = CASE
    WHEN team1 = 'Delhi Daredevils'            THEN 'Delhi Capitals'
    WHEN team1 = 'Deccan Chargers'             THEN 'Sunrisers Hyderabad'
    WHEN team1 = 'Kings XI Punjab'             THEN 'Punjab Kings'
    WHEN team1 = 'Royal Challengers Bangalore' THEN 'Royal Challengers Bengaluru'
    WHEN team1 = 'Rising Pune Supergiant'      THEN 'Rising Pune Supergiants'
    WHEN team1 = 'Pune Warriors'               THEN 'Pune Warriors India'
    ELSE team1
END;

-- 2.4 Standardise team names — team2 column
UPDATE ipl_matches
SET team2 = CASE
    WHEN team2 = 'Delhi Daredevils'            THEN 'Delhi Capitals'
    WHEN team2 = 'Deccan Chargers'             THEN 'Sunrisers Hyderabad'
    WHEN team2 = 'Kings XI Punjab'             THEN 'Punjab Kings'
    WHEN team2 = 'Royal Challengers Bangalore' THEN 'Royal Challengers Bengaluru'
    WHEN team2 = 'Rising Pune Supergiant'      THEN 'Rising Pune Supergiants'
    WHEN team2 = 'Pune Warriors'               THEN 'Pune Warriors India'
    ELSE team2
END;

-- 2.5 Standardise toss_winner
UPDATE ipl_matches
SET toss_winner = CASE
    WHEN toss_winner = 'Delhi Daredevils'            THEN 'Delhi Capitals'
    WHEN toss_winner = 'Deccan Chargers'             THEN 'Sunrisers Hyderabad'
    WHEN toss_winner = 'Kings XI Punjab'             THEN 'Punjab Kings'
    WHEN toss_winner = 'Royal Challengers Bangalore' THEN 'Royal Challengers Bengaluru'
    WHEN toss_winner = 'Rising Pune Supergiant'      THEN 'Rising Pune Supergiants'
    ELSE toss_winner
END;

-- 2.6 Standardise winner
UPDATE ipl_matches
SET winner = CASE
    WHEN winner = 'Delhi Daredevils'            THEN 'Delhi Capitals'
    WHEN winner = 'Deccan Chargers'             THEN 'Sunrisers Hyderabad'
    WHEN winner = 'Kings XI Punjab'             THEN 'Punjab Kings'
    WHEN winner = 'Royal Challengers Bangalore' THEN 'Royal Challengers Bengaluru'
    WHEN winner = 'Rising Pune Supergiant'      THEN 'Rising Pune Supergiants'
    ELSE winner
END;

-- 2.7 Add derived columns
ALTER TABLE ipl_matches
    ADD COLUMN season_year         INT,
    ADD COLUMN is_valid_result     BOOLEAN,
    ADD COLUMN toss_won_match_too  BOOLEAN;

-- 2.8 Populate derived columns
UPDATE ipl_matches
SET
    season_year        = 2007 + season,
    is_valid_result    = CASE
                             WHEN result IN ('no result', 'abandoned') THEN FALSE
                             WHEN winner IS NULL                        THEN FALSE
                             ELSE TRUE
                         END,
    toss_won_match_too = (toss_winner = winner);

-- 2.9 Create clean view (use this for all analysis)
CREATE OR REPLACE VIEW vw_clean_matches AS
SELECT *
FROM  ipl_matches
WHERE is_valid_result = TRUE;

-- 2.10 Verify cleaning results
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN is_valid_result THEN 1 ELSE 0 END) AS valid_matches,
    SUM(CASE WHEN NOT is_valid_result THEN 1 ELSE 0 END) AS excluded_matches,
    COUNT(DISTINCT season_year) AS seasons,
    COUNT(DISTINCT winner) AS unique_winners
FROM ipl_matches;


-- ============================================================
-- SECTION 3: BASIC QUERIES (10 Questions)
-- ============================================================

-- Q1. Total matches played in each season
SELECT season_year, COUNT(*) AS total_matches
FROM  vw_clean_matches
GROUP BY season_year
ORDER BY season_year;

-- Q2. Team with the most wins overall
SELECT winner, COUNT(*) AS wins
FROM  vw_clean_matches
GROUP BY winner
ORDER BY wins DESC
LIMIT 10;

-- Q3. Matches won by runs vs by wickets
SELECT result, COUNT(*) AS count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM  vw_clean_matches
GROUP BY result
ORDER BY count DESC;

-- Q4. Top 15 Player of the Match award winners
SELECT player_of_match, COUNT(*) AS awards
FROM  vw_clean_matches
WHERE player_of_match IS NOT NULL
GROUP BY player_of_match
ORDER BY awards DESC
LIMIT 15;

-- Q5. How often does the toss winner also win the match?
SELECT
    SUM(CASE WHEN toss_won_match_too THEN 1 ELSE 0 END) AS toss_and_win,
    COUNT(*) AS total_valid_matches,
    ROUND(100.0 * SUM(CASE WHEN toss_won_match_too THEN 1 ELSE 0 END) / COUNT(*), 2) AS toss_win_pct
FROM vw_clean_matches;

-- Q6. Cities that hosted the most matches
SELECT city, COUNT(*) AS matches_hosted
FROM  vw_clean_matches
GROUP BY city
ORDER BY matches_hosted DESC
LIMIT 10;

-- Q7. Toss decision distribution — bat vs field
SELECT
    toss_decision,
    COUNT(*) AS count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM  vw_clean_matches
GROUP BY toss_decision;

-- Q8. Season with highest average winning margin (runs only)
SELECT
    season_year,
    COUNT(*) AS matches,
    ROUND(AVG(result_margin), 1) AS avg_margin_runs
FROM  vw_clean_matches
WHERE result = 'runs'
GROUP BY season_year
ORDER BY avg_margin_runs DESC;

-- Q9. Total super over matches
SELECT
    COUNT(*) AS super_over_matches,
    GROUP_CONCAT(CONCAT(team1, ' vs ', team2, ' (', season_year, ')') ORDER BY match_date SEPARATOR ' | ') AS match_list
FROM ipl_matches
WHERE super_over = 'Y';
-- Note: Use STRING_AGG for PostgreSQL instead of GROUP_CONCAT

-- Q10. Match type breakdown
SELECT match_type, COUNT(*) AS count
FROM  ipl_matches
GROUP BY match_type
ORDER BY count DESC;


-- ============================================================
-- SECTION 4: INTERMEDIATE QUERIES (10 Questions)
-- ============================================================

-- Q11. Win percentage of each team (wins / total matches played)
WITH all_played AS (
    SELECT team1 AS team, COUNT(*) AS matches FROM vw_clean_matches GROUP BY team1
    UNION ALL
    SELECT team2, COUNT(*) FROM vw_clean_matches GROUP BY team2
),
team_played AS (
    SELECT team, SUM(matches) AS total_played FROM all_played GROUP BY team
),
team_wins AS (
    SELECT winner AS team, COUNT(*) AS wins FROM vw_clean_matches GROUP BY winner
)
SELECT
    p.team,
    p.total_played,
    COALESCE(w.wins, 0) AS total_wins,
    ROUND(100.0 * COALESCE(w.wins, 0) / p.total_played, 2) AS win_pct
FROM      team_played p
LEFT JOIN team_wins   w ON p.team = w.team
ORDER BY  win_pct DESC;

-- Q12. Win rate when choosing to field after winning toss — by team
SELECT
    toss_winner AS team,
    SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) AS times_chose_field,
    SUM(CASE WHEN toss_decision = 'field' AND toss_won_match_too THEN 1 ELSE 0 END) AS won_after_fielding,
    ROUND(
        100.0 * SUM(CASE WHEN toss_decision = 'field' AND toss_won_match_too THEN 1 ELSE 0 END)
              / NULLIF(SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END), 0),
        2
    ) AS field_win_pct
FROM vw_clean_matches
GROUP BY toss_winner
HAVING SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) >= 10
ORDER BY field_win_pct DESC;

-- Q13. Most dominant win ever — largest margin by runs
SELECT winner, team1, team2, match_date, season_year, result_margin, venue
FROM  vw_clean_matches
WHERE result = 'runs'
  AND result_margin = (
      SELECT MAX(result_margin) FROM vw_clean_matches WHERE result = 'runs'
  );

-- Q14. POTM leaders per season who won 3+ awards
SELECT player_of_match, season_year, COUNT(*) AS awards
FROM  vw_clean_matches
WHERE player_of_match IS NOT NULL
GROUP BY player_of_match, season_year
HAVING COUNT(*) >= 3
ORDER BY season_year, awards DESC;

-- Q15. Venue win rate for fielding-first teams
SELECT
    city,
    COUNT(*) AS total_matches,
    SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) AS field_first_count,
    ROUND(
        100.0 * SUM(CASE WHEN toss_decision = 'field' AND toss_won_match_too THEN 1 ELSE 0 END)
              / NULLIF(SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END), 0),
        2
    ) AS field_win_pct
FROM vw_clean_matches
GROUP BY city
HAVING COUNT(*) >= 15
ORDER BY field_win_pct DESC;

-- Q16. Teams with most finals appearances
SELECT
    team,
    COUNT(*) AS finals_played,
    SUM(CASE WHEN is_winner THEN 1 ELSE 0 END) AS finals_won
FROM (
    SELECT team1 AS team, winner = team1 AS is_winner FROM ipl_matches WHERE match_type = 'Final'
    UNION ALL
    SELECT team2, winner = team2 FROM ipl_matches WHERE match_type = 'Final'
) t
GROUP BY team
ORDER BY finals_played DESC;

-- Q17. All super over matches — detailed view
SELECT
    team1, team2, winner, match_date, season_year, venue, city
FROM ipl_matches
WHERE super_over = 'Y'
ORDER BY match_date;

-- Q18. Season with most unique POTM winners (diversity measure)
SELECT season_year, COUNT(DISTINCT player_of_match) AS unique_potm_winners
FROM  vw_clean_matches
WHERE player_of_match IS NOT NULL
GROUP BY season_year
ORDER BY unique_potm_winners DESC;

-- Q19. Head-to-head record between Mumbai Indians and Chennai Super Kings
SELECT
    winner,
    COUNT(*) AS wins
FROM vw_clean_matches
WHERE (team1 IN ('Mumbai Indians', 'Chennai Super Kings')
   AND team2 IN ('Mumbai Indians', 'Chennai Super Kings'))
GROUP BY winner;

-- Q20. Teams with best record in Finals (IPL Champions list)
SELECT winner AS champion, match_date AS final_date, season_year,
    team1 AS finalist_1, team2 AS finalist_2, result_margin, result
FROM ipl_matches
WHERE match_type = 'Final'
  AND winner IS NOT NULL
ORDER BY match_date;


-- ============================================================
-- SECTION 5: ADVANCED QUERIES (10 Questions)
-- ============================================================

-- Q21. Rank teams by wins within each season using DENSE_RANK
WITH season_wins AS (
    SELECT season_year, winner AS team, COUNT(*) AS wins
    FROM  vw_clean_matches
    GROUP BY season_year, winner
)
SELECT
    season_year,
    team,
    wins,
    DENSE_RANK() OVER (
        PARTITION BY season_year
        ORDER BY wins DESC
    ) AS season_rank
FROM  season_wins
ORDER BY season_year, season_rank;

-- Q22. Longest consecutive winning streak per team (gaps-and-islands)
WITH match_seq AS (
    SELECT
        winner,
        match_date,
        ROW_NUMBER() OVER (ORDER BY match_date) -
        ROW_NUMBER() OVER (PARTITION BY winner ORDER BY match_date) AS streak_group
    FROM vw_clean_matches
),
streaks AS (
    SELECT winner, streak_group, COUNT(*) AS streak_len
    FROM  match_seq
    GROUP BY winner, streak_group
)
SELECT winner, MAX(streak_len) AS longest_winning_streak
FROM  streaks
GROUP BY winner
ORDER BY longest_winning_streak DESC
LIMIT 10;

-- Q23. Season-over-season win change per team using LAG()
WITH season_wins AS (
    SELECT season_year, winner AS team, COUNT(*) AS wins
    FROM  vw_clean_matches
    GROUP BY season_year, winner
)
SELECT
    team,
    season_year,
    wins,
    LAG(wins) OVER (PARTITION BY team ORDER BY season_year) AS prev_season_wins,
    wins - LAG(wins) OVER (PARTITION BY team ORDER BY season_year) AS yoy_change
FROM season_wins
ORDER BY team, season_year;

-- Q24. Cumulative (running total) wins for Mumbai Indians
WITH mi_wins AS (
    SELECT season_year, COUNT(*) AS wins
    FROM  vw_clean_matches
    WHERE winner = 'Mumbai Indians'
    GROUP BY season_year
)
SELECT
    season_year,
    wins,
    SUM(wins) OVER (ORDER BY season_year ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_wins
FROM mi_wins
ORDER BY season_year;

-- Q25. Top POTM winner per season — ROW_NUMBER() approach
WITH potm_ranked AS (
    SELECT
        player_of_match,
        season_year,
        COUNT(*) AS awards,
        ROW_NUMBER() OVER (
            PARTITION BY season_year
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM  vw_clean_matches
    WHERE player_of_match IS NOT NULL
    GROUP BY player_of_match, season_year
)
SELECT player_of_match AS top_potm_player, season_year, awards
FROM  potm_ranked
WHERE rn = 1
ORDER BY season_year;

-- Q26. Percentile rank of each team by total wins — PERCENT_RANK()
WITH team_wins AS (
    SELECT winner AS team, COUNT(*) AS total_wins
    FROM  vw_clean_matches
    GROUP BY winner
)
SELECT
    team,
    total_wins,
    ROUND(100.0 * PERCENT_RANK() OVER (ORDER BY total_wins), 1) AS win_percentile
FROM team_wins
ORDER BY total_wins DESC;

-- Q27. 3-season moving average win rate per team
WITH season_wins AS (
    SELECT season_year, winner AS team, COUNT(*) AS wins
    FROM  vw_clean_matches
    GROUP BY season_year, winner
)
SELECT
    team,
    season_year,
    wins,
    ROUND(
        AVG(wins) OVER (
            PARTITION BY team
            ORDER BY season_year
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    ) AS moving_3season_avg
FROM season_wins
ORDER BY team, season_year;

-- Q28. Complete IPL champion history (all Finals results)
SELECT
    season_year,
    winner AS ipl_champion,
    CASE WHEN team1 = winner THEN team2 ELSE team1 END AS runner_up,
    result_margin,
    result AS won_by,
    venue
FROM ipl_matches
WHERE match_type = 'Final'
  AND winner IS NOT NULL
ORDER BY season_year;

-- Q29. First and last match date hosted per city
SELECT
    city,
    MIN(match_date) AS first_match,
    MAX(match_date) AS latest_match,
    COUNT(*) AS total_matches,
    DATEDIFF(MAX(match_date), MIN(match_date)) AS days_span
FROM vw_clean_matches
GROUP BY city
ORDER BY total_matches DESC;

-- Q30. Recurring fixtures — same two teams meeting across multiple seasons
SELECT
    LEAST(team1, team2) AS team_a,
    GREATEST(team1, team2) AS team_b,
    COUNT(*) AS total_meetings,
    COUNT(DISTINCT season_year) AS seasons_met,
    SUM(CASE WHEN winner = LEAST(team1, team2) THEN 1 ELSE 0 END) AS team_a_wins,
    SUM(CASE WHEN winner = GREATEST(team1, team2) THEN 1 ELSE 0 END) AS team_b_wins
FROM vw_clean_matches
GROUP BY LEAST(team1, team2), GREATEST(team1, team2)
ORDER BY total_meetings DESC
LIMIT 15;


-- ============================================================
-- SECTION 6: BUSINESS INSIGHT QUERIES
-- ============================================================

-- BI-1. Toss impact analysis — overall
SELECT
    toss_decision,
    COUNT(*) AS total_matches,
    SUM(CASE WHEN toss_won_match_too THEN 1 ELSE 0 END) AS won_match,
    ROUND(100.0 * SUM(CASE WHEN toss_won_match_too THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct,
    ROUND(100.0 * SUM(CASE WHEN NOT toss_won_match_too THEN 1 ELSE 0 END) / COUNT(*), 2) AS loss_pct
FROM vw_clean_matches
GROUP BY toss_decision;

-- BI-2. Toss impact trend — has it changed over seasons?
SELECT
    season_year,
    toss_decision,
    COUNT(*) AS matches,
    ROUND(100.0 * SUM(CASE WHEN toss_won_match_too THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM vw_clean_matches
GROUP BY season_year, toss_decision
ORDER BY season_year, toss_decision;

-- BI-3. Team win percentage per season (for line chart)
WITH all_matches AS (
    SELECT team1 AS team, season_year, winner FROM vw_clean_matches
    UNION ALL
    SELECT team2, season_year, winner FROM vw_clean_matches
)
SELECT
    team,
    season_year,
    COUNT(*) AS played,
    SUM(CASE WHEN winner = team THEN 1 ELSE 0 END) AS wins,
    ROUND(100.0 * SUM(CASE WHEN winner = team THEN 1 ELSE 0 END) / COUNT(*), 2) AS win_pct
FROM  all_matches
GROUP BY team, season_year
ORDER BY team, season_year;

-- BI-4. Player consistency — POTM awards across seasons
SELECT
    player_of_match,
    COUNT(*) AS total_awards,
    COUNT(DISTINCT season_year) AS seasons_won_in,
    MIN(season_year) AS first_season,
    MAX(season_year) AS last_season,
    MAX(season_year) - MIN(season_year) + 1 AS career_span_seasons
FROM  vw_clean_matches
WHERE player_of_match IS NOT NULL
GROUP BY player_of_match
HAVING COUNT(*) >= 5
ORDER BY total_awards DESC, seasons_won_in DESC
LIMIT 20;

-- BI-5. Venue performance — batting vs fielding advantage
SELECT
    city,
    COUNT(*) AS total_matches,
    ROUND(AVG(result_margin), 1) AS avg_margin,
    SUM(CASE WHEN result = 'runs' THEN 1 ELSE 0 END) AS wins_batting_first,
    SUM(CASE WHEN result = 'wickets' THEN 1 ELSE 0 END) AS wins_fielding_first,
    ROUND(100.0 * SUM(CASE WHEN result = 'runs' THEN 1 ELSE 0 END) / COUNT(*), 1) AS batting_first_win_pct
FROM  vw_clean_matches
GROUP BY city
HAVING COUNT(*) >= 15
ORDER BY avg_margin DESC;

-- BI-6. Most dominant team per decade
SELECT
    CASE
        WHEN season_year BETWEEN 2008 AND 2013 THEN 'Era 1 (2008-2013)'
        WHEN season_year BETWEEN 2014 AND 2019 THEN 'Era 2 (2014-2019)'
        ELSE 'Era 3 (2020-2025)'
    END AS era,
    winner AS team,
    COUNT(*) AS wins
FROM vw_clean_matches
GROUP BY era, winner
ORDER BY era, wins DESC;

-- BI-7. Super over match analysis
SELECT
    team1, team2, winner AS super_over_winner,
    match_date, season_year, city, venue
FROM ipl_matches
WHERE super_over = 'Y'
ORDER BY match_date;

-- BI-8. Closest matches — wins by 1 run or 1 wicket
SELECT
    winner, team1, team2, match_date, season_year,
    result, result_margin, city
FROM vw_clean_matches
WHERE result_margin = 1
ORDER BY match_date;

-- BI-9. Teams that improved most from one season to next (biggest YoY win jump)
WITH season_wins AS (
    SELECT season_year, winner AS team, COUNT(*) AS wins
    FROM  vw_clean_matches
    GROUP BY season_year, winner
),
yoy AS (
    SELECT team, season_year, wins,
        LAG(wins) OVER (PARTITION BY team ORDER BY season_year) AS prev_wins
    FROM season_wins
)
SELECT team, season_year, wins, prev_wins, (wins - prev_wins) AS improvement
FROM  yoy
WHERE prev_wins IS NOT NULL
ORDER BY improvement DESC
LIMIT 10;

-- BI-10. Overall franchise scorecard — complete summary
WITH all_matches AS (
    SELECT team1 AS team, season_year, winner FROM vw_clean_matches
    UNION ALL
    SELECT team2, season_year, winner FROM vw_clean_matches
),
base_stats AS (
    SELECT
        team,
        COUNT(*) AS total_played,
        SUM(CASE WHEN winner = team THEN 1 ELSE 0 END) AS total_wins,
        COUNT(DISTINCT season_year) AS seasons_participated
    FROM all_matches
    GROUP BY team
),
potm_stats AS (
    SELECT player_of_match AS team, COUNT(*) AS potm_count
    FROM   vw_clean_matches
    WHERE  player_of_match IS NOT NULL
    GROUP BY player_of_match
),
title_count AS (
    SELECT winner AS team, COUNT(*) AS titles
    FROM   ipl_matches
    WHERE  match_type = 'Final' AND winner IS NOT NULL
    GROUP BY winner
)
SELECT
    b.team,
    b.seasons_participated,
    b.total_played,
    b.total_wins,
    (b.total_played - b.total_wins) AS total_losses,
    ROUND(100.0 * b.total_wins / b.total_played, 2) AS win_pct,
    COALESCE(t.titles, 0) AS ipl_titles
FROM      base_stats   b
LEFT JOIN title_count  t ON b.team = t.team
ORDER BY  win_pct DESC;

