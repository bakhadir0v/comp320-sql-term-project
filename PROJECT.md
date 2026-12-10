# Dinosaur Game Database

A SQLite database and terminal app for a replica of Chrome's dinosaur game: a dinosaur runs, jumps over cacti, and the score climbs until it hits one. The best score is the number a player tries to beat.

## Dataset

There is no external dataset. The data is the game's own records, with a small hand-made sample in `dinogame.sql`:

| Table | What a row is | Sample rows |
|---|---|---|
| `Player` | a person who plays (`player_id`, `username`) | 3 |
| `Game` | one run, with its score (`game_id`, `player_id`, `started_at`, `ended_at`, `score`) | 4 |
| `Obstacle` | a cactus in a game (`game_id`, `obstacle_no`, `width`, `height`, `hit`) | 14 |
| `Jump` | a jump in a game (`game_id`, `jump_no`, `score_at_jump`) | 11 |

The best score is not stored. It is calculated with `MAX(score)` so it can never disagree with the games.

## Relationships

- **Player → Game: one to many.** A player plays many games, and each game belongs to one player (`Game.player_id` is a foreign key). A player who still has games cannot be deleted.
- **Game → Obstacle: one to many.** `Obstacle` is a weak entity: it is identified by `game_id` plus `obstacle_no`, and has no meaning without its game.
- **Game → Jump: one to many.** `Jump` is a weak entity too, identified by `game_id` plus `jump_no`.
- Deleting a game also deletes its obstacles and jumps (`ON DELETE CASCADE`).

The ER diagram is in `dinogame_er.png`.

`app.py` covers `Player` and `Game` only. `Obstacle` and `Jump` are in the full model and in the sample queries in `dinogame.sql`.

## How to run

Requires Python 3. Nothing to install: SQLite comes with Python.

1. Put `app.py` in a folder and open a terminal there.
2. Run `python app.py` (or `python3 app.py`, or `py app.py` on Windows).
3. Type a number from the menu:
   - Players: create, list, search, update, delete.
   - Games: start, list (all or one player's), update score, end, delete, show best score.
   - Exit.

The first run creates an empty `dinogame.db` next to `app.py`. Data is kept between runs, so delete `dinogame.db` to start over.

**Optional, to start with the sample data:** before running `app.py`, build the database from the SQL file with `sqlite3 dinogame.db < dinogame.sql`. The example queries at the end of that file also run, so the result adds a player `dave`, adds one finished game, and deletes game 1.

Rules enforced by the database: usernames are unique, scores cannot be negative, and every game must belong to an existing player. Rules enforced by `app.py`: a score can only go up, and a finished game cannot be changed.
