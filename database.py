"""
database.py
===========
SQLite schema + helper functions for the Profit Predictor system.

Tables
------
users          – restaurant owner accounts
dishes         – dish catalogue per user
daily_dish_sales – per-dish revenue & profit each day (fed from the app)
daily_summary  – aggregated day-level totals + ML predictions
"""

import sqlite3
from contextlib import contextmanager
from datetime import datetime

DB_PATH = "profit_predictor.db"


# ─────────────────────────────────────────────
# Connection helper
# ─────────────────────────────────────────────
@contextmanager
def get_conn(db_path: str = DB_PATH):
    conn = sqlite3.connect(db_path)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


# ─────────────────────────────────────────────
# Schema creation
# ─────────────────────────────────────────────
SCHEMA = """
-- ── Users ────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    username      TEXT    NOT NULL UNIQUE,
    email         TEXT    NOT NULL UNIQUE,
    restaurant    TEXT    NOT NULL DEFAULT 'My Restaurant',
    created_at    TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ── Dishes ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dishes (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    dish_name     TEXT    NOT NULL,
    category      TEXT    NOT NULL DEFAULT 'Main',  -- Starter/Main/Dessert/Beverage
    base_price    REAL    NOT NULL DEFAULT 0.0,
    cost_price    REAL    NOT NULL DEFAULT 0.0,      -- ingredient cost
    is_active     INTEGER NOT NULL DEFAULT 1,
    created_at    TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE(user_id, dish_name)
);

-- ── Daily dish-level sales (fed from the app) ────────────────────────────
CREATE TABLE IF NOT EXISTS daily_dish_sales (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    dish_id       INTEGER NOT NULL REFERENCES dishes(id) ON DELETE CASCADE,
    sale_date     TEXT    NOT NULL,   -- ISO date YYYY-MM-DD
    quantity_sold INTEGER NOT NULL DEFAULT 0,
    revenue       REAL    NOT NULL DEFAULT 0.0,   -- quantity * sale_price
    profit        REAL    NOT NULL DEFAULT 0.0,   -- revenue - (quantity * cost_price)
    recorded_at   TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE(user_id, dish_id, sale_date)
);

-- ── Daily aggregated summary + ML predictions ────────────────────────────
CREATE TABLE IF NOT EXISTS daily_summary (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id         INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    summary_date    TEXT    NOT NULL,
    total_revenue   REAL    NOT NULL DEFAULT 0.0,
    total_profit    REAL    NOT NULL DEFAULT 0.0,
    dishes_sold     INTEGER NOT NULL DEFAULT 0,   -- unique dishes
    orders_count    INTEGER NOT NULL DEFAULT 0,   -- total quantity
    predicted_profit REAL,                        -- next-day ML prediction
    prediction_date TEXT,                         -- date the prediction is for
    model_version   TEXT,
    updated_at      TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE(user_id, summary_date)
);
"""


def init_db(db_path: str = DB_PATH):
    """Create all tables if they don't exist."""
    with get_conn(db_path) as conn:
        conn.executescript(SCHEMA)
    print(f"[DB] Database initialised at '{db_path}'")


# ─────────────────────────────────────────────
# CRUD helpers
# ─────────────────────────────────────────────

def add_user(username: str, email: str, restaurant: str = "My Restaurant",
             db_path: str = DB_PATH) -> int:
    with get_conn(db_path) as conn:
        cur = conn.execute(
            "INSERT INTO users (username, email, restaurant) VALUES (?,?,?)",
            (username, email, restaurant)
        )
        return cur.lastrowid


def add_dish(user_id: int, dish_name: str, category: str,
             base_price: float, cost_price: float,
             db_path: str = DB_PATH) -> int:
    with get_conn(db_path) as conn:
        cur = conn.execute(
            """INSERT INTO dishes (user_id, dish_name, category, base_price, cost_price)
               VALUES (?,?,?,?,?)""",
            (user_id, dish_name, category, base_price, cost_price)
        )
        return cur.lastrowid


def record_dish_sale(user_id: int, dish_id: int, sale_date: str,
                     quantity_sold: int, revenue: float, profit: float,
                     db_path: str = DB_PATH):
    with get_conn(db_path) as conn:
        conn.execute(
            """INSERT INTO daily_dish_sales
               (user_id, dish_id, sale_date, quantity_sold, revenue, profit)
               VALUES (?,?,?,?,?,?)
               ON CONFLICT(user_id, dish_id, sale_date)
               DO UPDATE SET quantity_sold=excluded.quantity_sold,
                             revenue=excluded.revenue,
                             profit=excluded.profit,
                             recorded_at=datetime('now')""",
            (user_id, dish_id, sale_date, quantity_sold, revenue, profit)
        )


def rebuild_daily_summary(user_id: int, db_path: str = DB_PATH):
    """Re-aggregate daily_dish_sales → daily_summary for a user."""
    with get_conn(db_path) as conn:
        rows = conn.execute(
            """SELECT sale_date,
                      SUM(revenue)       AS total_revenue,
                      SUM(profit)        AS total_profit,
                      COUNT(DISTINCT dish_id) AS dishes_sold,
                      SUM(quantity_sold) AS orders_count
               FROM daily_dish_sales
               WHERE user_id = ?
               GROUP BY sale_date""",
            (user_id,)
        ).fetchall()

        for r in rows:
            conn.execute(
                """INSERT INTO daily_summary
                   (user_id, summary_date, total_revenue, total_profit,
                    dishes_sold, orders_count)
                   VALUES (?,?,?,?,?,?)
                   ON CONFLICT(user_id, summary_date)
                   DO UPDATE SET total_revenue=excluded.total_revenue,
                                 total_profit=excluded.total_profit,
                                 dishes_sold=excluded.dishes_sold,
                                 orders_count=excluded.orders_count,
                                 updated_at=datetime('now')""",
                (user_id, r["sale_date"], r["total_revenue"],
                 r["total_profit"], r["dishes_sold"], r["orders_count"])
            )


def save_prediction(user_id: int, from_date: str, prediction_date: str,
                    predicted_profit: float, model_version: str,
                    db_path: str = DB_PATH):
    with get_conn(db_path) as conn:
        conn.execute(
            """UPDATE daily_summary
               SET predicted_profit = ?,
                   prediction_date  = ?,
                   model_version    = ?,
                   updated_at       = datetime('now')
               WHERE user_id = ? AND summary_date = ?""",
            (predicted_profit, prediction_date, model_version, user_id, from_date)
        )


def get_summary_history(user_id: int, limit: int = 90,
                        db_path: str = DB_PATH) -> list[dict]:
    with get_conn(db_path) as conn:
        rows = conn.execute(
            """SELECT * FROM daily_summary
               WHERE user_id = ?
               ORDER BY summary_date DESC LIMIT ?""",
            (user_id, limit)
        ).fetchall()
    return [dict(r) for r in rows]


def get_all_users(db_path: str = DB_PATH) -> list[dict]:
    with get_conn(db_path) as conn:
        rows = conn.execute("SELECT * FROM users ORDER BY id").fetchall()
    return [dict(r) for r in rows]


def get_dishes(user_id: int, db_path: str = DB_PATH) -> list[dict]:
    with get_conn(db_path) as conn:
        rows = conn.execute(
            "SELECT * FROM dishes WHERE user_id=? AND is_active=1 ORDER BY dish_name",
            (user_id,)
        ).fetchall()
    return [dict(r) for r in rows]
