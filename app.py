import sqlite3
# Connect to the database (or create it if it doesn't exist)
conn = sqlite3.connect("dinogame.db", isolation_level=None)
conn.execute("PRAGMA foreign_keys = ON")  # SQLite ignores foreign keys unless this is on

"""Creates the tables if they don't exist (same as in dinogame.sql)."""
conn.execute("""
    CREATE TABLE IF NOT EXISTS Player (
    player_id INTEGER PRIMARY KEY,
    username TEXT NOT NULL UNIQUE
    )
""")
conn.execute("""
    CREATE TABLE IF NOT EXISTS Game (
    game_id INTEGER PRIMARY KEY,
    player_id INTEGER NOT NULL REFERENCES Player(player_id),
    started_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at TEXT,
    score INTEGER NOT NULL DEFAULT 0 CHECK (score >= 0)
    )
""")

# ---------- Player ----------

def create_player(username):
    """Create a new player."""
    cursor = conn.execute("INSERT INTO Player (username) VALUES (?)", (username,))
    return cursor.lastrowid  # Return the ID of the inserted row

def list_players():
    """Return a list of all players."""
    return conn.execute("SELECT * FROM Player").fetchall()

def search_player(name):
    """Return players whose usernames contain the provided text."""
    return conn.execute(
        "SELECT * FROM Player WHERE username LIKE ? COLLATE NOCASE",
        (f"%{name}%",)
    ).fetchall()

def update_player(pid, username):
    """Change a player's username."""
    cursor = conn.execute("UPDATE Player SET username = ? WHERE player_id = ?", (username, pid))
    return cursor.rowcount > 0  # True if at least one row was updated

def delete_player(pid):
    """Delete a player (refused by the database if they still have games)."""
    cursor = conn.execute("DELETE FROM Player WHERE player_id = ?", (pid,))
    return cursor.rowcount > 0  # True if at least one row was deleted

# ---------- Game ----------

def start_game(pid):
    """Start a new game for a player (score starts at 0)."""
    cursor = conn.execute("INSERT INTO Game (player_id) VALUES (?)", (pid,))
    return cursor.lastrowid

def list_games(pid=None):
    """Return all games, or only the games of one player. Best score first."""
    if pid is None:
        return conn.execute("SELECT * FROM Game ORDER BY score DESC").fetchall()
    return conn.execute("SELECT * FROM Game WHERE player_id = ? ORDER BY score DESC", (pid,)).fetchall()

def best_score(pid):
    """Return a player's best score (None if they have no games)."""
    return conn.execute("SELECT MAX(score) FROM Game WHERE player_id = ?", (pid,)).fetchone()[0]

def update_score(gid, score):
    """Set the score of a running game. It can only go up."""
    cursor = conn.execute(
        "UPDATE Game SET score = ? WHERE game_id = ? AND ended_at IS NULL AND score <= ?",
        (score, gid, score)
    )
    return cursor.rowcount > 0

def end_game(gid):
    """End a running game (game over)."""
    cursor = conn.execute("UPDATE Game SET ended_at = CURRENT_TIMESTAMP WHERE game_id = ? AND ended_at IS NULL", (gid,))
    return cursor.rowcount > 0

def delete_game(gid):
    """Delete a game."""
    cursor = conn.execute("DELETE FROM Game WHERE game_id = ?", (gid,))
    return cursor.rowcount > 0

def main():
    while True:
        print("\nChoose an option:")
        print("1. Create player")
        print("2. List players")
        print("3. Search player")
        print("4. Update player")
        print("5. Delete player")
        print("6. Start game")
        print("7. List games")
        print("8. Update score")
        print("9. End game")
        print("10. Delete game")
        print("11. Show best score")
        print("12. Exit")
        choice = input("Enter your choice: ")

        try:
            if choice == "1":
                username = input("Enter username: ")
                print(f"Player created with id {create_player(username)}!")
            elif choice == "2":
                print("\nPlayers (player_id, username):")
                for player in list_players():
                    print(player)
            elif choice == "3":
                name = input("Enter name to search: ")
                players = search_player(name)
                print("\nMatching players:")
                for player in players:
                    print(player)
                if not players:
                    print("No matching players found.")
            elif choice == "4":
                pid = int(input("Enter id of player to update: "))
                new_name = input("Enter new username: ")
                if update_player(pid, new_name):
                    print("Player updated successfully!")
                else:
                    print("Player not found.")
            elif choice == "5":
                pid = int(input("Enter id of player to delete: "))
                if delete_player(pid):
                    print("Player deleted successfully!")
                else:
                    print("Player not found.")
            elif choice == "6":
                pid = int(input("Enter id of the player: "))
                print(f"Game started with id {start_game(pid)}!")
            elif choice == "7":
                text = input("Enter player id (or press Enter for all games): ")
                games = list_games(int(text)) if text else list_games()
                print("\nGames (game_id, player_id, started_at, ended_at, score):")
                for game in games:
                    print(game)
                if not games:
                    print("No games found.")
            elif choice == "8":
                gid = int(input("Enter id of game: "))
                score = int(input("Enter new score: "))
                if update_score(gid, score):
                    print("Score updated successfully!")
                else:
                    print("Game not found, already over, or score is lower than the current one.")
            elif choice == "9":
                gid = int(input("Enter id of game to end: "))
                if end_game(gid):
                    print("Game over!")
                else:
                    print("Game not found or already over.")
            elif choice == "10":
                gid = int(input("Enter id of game to delete: "))
                if delete_game(gid):
                    print("Game deleted successfully!")
                else:
                    print("Game not found.")
            elif choice == "11":
                pid = int(input("Enter id of the player: "))
                best = best_score(pid)
                print("No games yet." if best is None else f"Best score: {best}")
            elif choice == "12":
                print("Exiting...")
                break
            else:
                print("Invalid choice, please try again.")
        except ValueError:
            print("Please type a whole number where a number is expected.")
        except sqlite3.IntegrityError:
            print("Not allowed: username already taken, player not found, or player still has games.")

    conn.close()
    print("Database connection closed.")

if __name__ == "__main__":
    main()