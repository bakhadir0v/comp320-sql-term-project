-- ============================================================
-- COMP 320 - Dinosaur Game (Chrome dino replica) - SQLite
-- Run the whole file top to bottom. Plain SQL, no dot-commands.
--
-- ENTITIES
--   Player   (strong)  one row per person
--   Game     (strong)  one row per run; Game.score is the score meter
--   Obstacle (weak)    cacti spawned in a game; identified by (game_id, obstacle_no)
--   Jump     (weak)    jumps made in a game;    identified by (game_id, jump_no)
--
-- RELATIONSHIPS
--   Player 1 --- N Game      (a player plays many games)
--   Game   1 --- N Obstacle  (identifying)
--   Game   1 --- N Jump      (identifying)
--
-- The dinosaur IS the player, so it needs no table of its own.
-- "Best score" is NOT stored separately: it is MAX(Game.score),
-- which avoids a second copy that could go out of sync.
-- ============================================================

PRAGMA foreign_keys = ON;   -- SQLite ignores foreign keys unless this is set

DROP TABLE IF EXISTS Jump;
DROP TABLE IF EXISTS Obstacle;
DROP TABLE IF EXISTS Game;
DROP TABLE IF EXISTS Player;

-- ---------- SCHEMA ----------

CREATE TABLE Player (
    player_id INTEGER PRIMARY KEY,
    username  TEXT NOT NULL UNIQUE
);

CREATE TABLE Game (
    game_id    INTEGER PRIMARY KEY,
    player_id  INTEGER NOT NULL REFERENCES Player(player_id),
    started_at TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at   TEXT,                                   -- NULL while the run is still going
    score      INTEGER NOT NULL DEFAULT 0 CHECK (score >= 0)
);

CREATE TABLE Obstacle (                                -- weak: needs a Game
    game_id     INTEGER NOT NULL REFERENCES Game(game_id) ON DELETE CASCADE,
    obstacle_no INTEGER NOT NULL,                      -- 1, 2, 3... within the game
    width       INTEGER NOT NULL CHECK (width  > 0),   -- varies for variety
    height      INTEGER NOT NULL CHECK (height > 0),   -- varies for variety
    hit         INTEGER NOT NULL DEFAULT 0 CHECK (hit IN (0, 1)),  -- 1 = this cactus ended the run
    PRIMARY KEY (game_id, obstacle_no)
);

CREATE TABLE Jump (                                    -- weak: needs a Game
    game_id       INTEGER NOT NULL REFERENCES Game(game_id) ON DELETE CASCADE,
    jump_no       INTEGER NOT NULL,                    -- 1, 2, 3... within the game
    score_at_jump INTEGER NOT NULL CHECK (score_at_jump >= 0),
    PRIMARY KEY (game_id, jump_no)
);

-- ---------- SAMPLE DATA ----------

INSERT INTO Player (player_id, username) VALUES
    (1, 'alice'),
    (2, 'bob'),
    (3, 'carol');

INSERT INTO Game (game_id, player_id, started_at, ended_at, score) VALUES
    (1, 1, '2026-12-01 10:00:00', '2026-12-01 10:00:40',  420),
    (2, 1, '2026-12-01 10:05:00', '2026-12-01 10:06:30', 1250),   -- alice's best
    (3, 2, '2026-12-02 18:30:00', '2026-12-02 18:31:10',  800),
    (4, 3, '2026-12-03 09:15:00', '2026-12-03 09:15:25',  300);

-- Cacti: small = 17 wide x 35 tall, large = 25 x 50; clusters are multiples of the width.
-- hit = 1 marks the cactus that ended the run (always the last one).
INSERT INTO Obstacle (game_id, obstacle_no, width, height, hit) VALUES
    (1, 1, 17, 35, 0), (1, 2, 34, 35, 0), (1, 3, 25, 50, 1),
    (2, 1, 17, 35, 0), (2, 2, 25, 50, 0), (2, 3, 51, 35, 0), (2, 4, 50, 50, 0), (2, 5, 51, 35, 1),
    (3, 1, 34, 35, 0), (3, 2, 17, 35, 0), (3, 3, 75, 50, 0), (3, 4, 25, 50, 1),
    (4, 1, 17, 35, 0), (4, 2, 34, 35, 1);

INSERT INTO Jump (game_id, jump_no, score_at_jump) VALUES
    (1, 1, 150), (1, 2, 290),
    (2, 1, 100), (2, 2, 380), (2, 3, 640), (2, 4, 900), (2, 5, 1100),
    (3, 1, 200), (3, 2, 450), (3, 3, 700),
    (4, 1, 120);

-- ============================================================
-- SAMPLE QUERIES - one per thing a player can do
-- Sections 1-6 play a whole new game (game_id 5) as alice, in order.
-- ============================================================


-- 1. Start a new game (score starts at 0, ended_at stays NULL)
INSERT INTO Game (player_id) VALUES ((SELECT player_id FROM Player WHERE username = 'alice'));

-- 2. A cactus appears (random size). The next obstacle_no is worked out automatically.
INSERT INTO Obstacle (game_id, obstacle_no, width, height)
SELECT 5, COALESCE(MAX(obstacle_no), 0) + 1, 17, 35
FROM Obstacle WHERE game_id = 5;

-- 3. Score meter goes up while the dino runs (game loop writes the current score)
UPDATE Game SET score = 500 WHERE game_id = 5 AND ended_at IS NULL;

-- 4. Dino jumps (records the score at the moment of the jump)
INSERT INTO Jump (game_id, jump_no, score_at_jump)
SELECT 5, (SELECT COALESCE(MAX(jump_no), 0) + 1 FROM Jump WHERE game_id = 5), score
FROM Game WHERE game_id = 5;

-- 5 again + 4 again: a second, bigger cactus appears and the score keeps climbing
INSERT INTO Obstacle (game_id, obstacle_no, width, height)
SELECT 5, COALESCE(MAX(obstacle_no), 0) + 1, 50, 50
FROM Obstacle WHERE game_id = 5;
UPDATE Game SET score = 1400 WHERE game_id = 5 AND ended_at IS NULL;

-- 6. Dino hits a cactus -> game over: mark that cactus and stop the game
UPDATE Obstacle SET hit = 1
WHERE game_id = 5
  AND obstacle_no = (SELECT MAX(obstacle_no) FROM Obstacle WHERE game_id = 5);
UPDATE Game SET ended_at = CURRENT_TIMESTAMP WHERE game_id = 5;

-- 7. Final score of the game just played, and did it beat the previous best?
SELECT g.score AS this_score,
       (SELECT MAX(score) FROM Game
         WHERE player_id = g.player_id AND game_id <> g.game_id) AS previous_best,
       g.score > COALESCE((SELECT MAX(score) FROM Game
                            WHERE player_id = g.player_id AND game_id <> g.game_id), 0) AS new_record
FROM Game g
WHERE g.game_id = 5;

-- 8. Show my best score (the "HI" number on screen)
SELECT MAX(score) AS best_score
FROM Game
WHERE player_id = (SELECT player_id FROM Player WHERE username = 'alice');

-- 9. Leaderboard: top 5 players by best score
SELECT p.username, MAX(g.score) AS best_score
FROM Player p
JOIN Game g ON g.player_id = p.player_id
WHERE g.ended_at IS NOT NULL
GROUP BY p.player_id
ORDER BY best_score DESC
LIMIT 5;


-- 10. Which cactus ended each of my games?
SELECT g.game_id, o.width, o.height
FROM Game g
JOIN Obstacle o ON o.game_id = g.game_id AND o.hit = 1
JOIN Player p   ON p.player_id = g.player_id
WHERE p.username = 'alice'
ORDER BY g.game_id;

-- 11. Delete one of my old games (its cacti and jumps are removed too, via ON DELETE CASCADE)
DELETE FROM Game WHERE game_id = 1;