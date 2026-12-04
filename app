import random
import sqlite3
from datetime import datetime
from flask import Flask, jsonify, render_template, request

app = Flask(__name__)
DB_NAME = "quotes.db"

QUOTES = [
    {"text": "Simplicity is the soul of efficiency.", "author": "Austin Freeman", "category": "Tech"},
    {"text": "First, solve the problem. Then, write the code.", "author": "John Johnson", "category": "Tech"},
    {"text": "Make it work, make it right, make it fast.", "author": "Kent Beck", "category": "Tech"},
    {"text": "The only way to do great work is to love what you do.", "author": "Steve Jobs", "category": "Motivation"},
    {"text": "It always seems impossible until it's done.", "author": "Nelson Mandela", "category": "Motivation"},
    {"text": "Action is the foundational key to all success.", "author": "Pablo Picasso", "category": "Motivation"},
    {"text": "Knowing yourself is the beginning of all wisdom.", "author": "Aristotle", "category": "Wisdom"},
    {"text": "The unexamined life is not worth living.", "author": "Socrates", "category": "Wisdom"},
    {"text": "In the middle of difficulty lies opportunity.", "author": "Albert Einstein", "category": "Wisdom"},
]


def init_db():
    with sqlite3.connect(DB_NAME) as conn:
        conn.execute("""
            CREATE TABLE IF NOT EXISTS quote_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                quote_text TEXT NOT NULL,
                author TEXT NOT NULL,
                category TEXT NOT NULL,
                generated_at TEXT NOT NULL
            )
        """)


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/generate", methods=["POST"])
def generate_quote():
    data = request.get_json() or {}
    category = (data.get("category") or "All").strip()
    last_text = (data.get("last_text") or "").strip()

    pool = QUOTES if category == "All" else [q for q in QUOTES if q["category"] == category]
    if not pool:
        pool = QUOTES

    # Avoid repeating the immediately preceding quote when possible
    candidates = [q for q in pool if q["text"] != last_text] or pool
    selected = random.choice(candidates)

    generated_at = datetime.now().strftime("%b %d, %I:%M:%S %p")

    with sqlite3.connect(DB_NAME) as conn:
        cursor = conn.execute(
            """
            INSERT INTO quote_history (quote_text, author, category, generated_at)
            VALUES (?, ?, ?, ?)
            """,
            (selected["text"], selected["author"], selected["category"], generated_at),
        )
        entry_id = cursor.lastrowid

    return jsonify({
        "id": entry_id,
        "quote_text": selected["text"],
        "author": selected["author"],
        "category": selected["category"],
        "generated_at": generated_at,
    }), 201


@app.route("/api/history", methods=["GET"])
def get_history():
    with sqlite3.connect(DB_NAME) as conn:
        conn.row_factory = sqlite3.Row
        cursor = conn.execute(
            "SELECT * FROM quote_history ORDER BY id DESC LIMIT 50"
        )
        history = [dict(row) for row in cursor.fetchall()]
    return jsonify(history)


@app.route("/api/history", methods=["DELETE"])
def clear_history():
    with sqlite3.connect(DB_NAME) as conn:
        conn.execute("DELETE FROM quote_history")
    return jsonify({"status": "cleared"})


if __name__ == "__main__":
    init_db()
    app.run(debug=True)
