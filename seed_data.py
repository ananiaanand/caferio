"""
seed_data.py
============
Generates realistic 90-day restaurant demo data using the original Caferio
dish catalogue, then trains the ML model.
Run once:  python seed_data.py
"""

import random
import numpy as np
from datetime import date, timedelta

from database import (
    init_db, add_user, add_dish, record_dish_sale, rebuild_daily_summary
)
from ml_model import train_model, predict_next_day

random.seed(42)
np.random.seed(42)


# ─── Original Caferio Dish catalogue ─────────────────────────────────────────
# (name, category, sale_price, cost_price, weekday_demand, weekend_demand)
# category: Starter / Main / Dessert / Beverage / Bread
DISHES = [
    # ── Burgers ──────────────────────────────────────────────────────────────
    ("Crispy Chicken Sando",       "Main",    180, 72,  45, 75),
    ("Aloo Tikki Burger",          "Main",    120, 48,  50, 80),
    ("Tandoori Chicken Burger",    "Main",    220, 88,  40, 70),
    ("Paneer Tikka Burger",        "Main",    160, 64,  42, 72),
    ("Lamb Kebab Burger",          "Main",    240, 96,  25, 45),
    ("Fish Burger",                "Main",    200, 80,  30, 55),
    ("Smash Burger",               "Main",    190, 76,  35, 60),
    ("Juicy Lucy",                 "Main",    250, 100, 20, 40),
    ("Plant-Based Burger",         "Main",    210, 84,  22, 42),
    ("Breakfast Egg Burger",       "Main",    150, 60,  28, 50),
    # ── Pizzas ───────────────────────────────────────────────────────────────
    ("Woodfire Pepperoni Pizza",   "Main",    280, 112, 30, 55),
    ("Margherita Pizza",           "Main",    190, 76,  35, 60),
    ("BBQ Chicken Pizza",          "Main",    270, 108, 28, 50),
    ("Mushroom Truffle Pizza",     "Main",    290, 116, 22, 42),
    ("Veggie Supreme Pizza",       "Main",    240, 96,  25, 48),
    ("Paneer Tikka Pizza",         "Main",    260, 104, 24, 46),
    # ── Salads ───────────────────────────────────────────────────────────────
    ("Green Goddess Bowl",         "Starter", 240, 96,  20, 38),
    ("Classic Caesar Salad",       "Starter", 220, 88,  22, 42),
    ("Greek Quinoa Salad",         "Starter", 280, 112, 18, 35),
    ("Avocado Citrus Salad",       "Starter", 310, 124, 15, 30),
    ("Asian Sesame Chicken Salad", "Starter", 340, 136, 14, 28),
    ("Mediterranean Chickpea Salad","Starter",260, 104, 16, 32),
]


def generate_demo_data():
    init_db()

    # ── Create admin user ─────────────────────────────────────────────────────
    try:
        user_id = add_user(
            username="caferioadmin",
            email="caferioadmin@gmail.com",
            restaurant="Caferio"
        )
        print(f"[SEED] Created user id={user_id}")
    except Exception:
        from database import get_conn
        with get_conn() as conn:
            user_id = conn.execute(
                "SELECT id FROM users WHERE username='caferioadmin'"
            ).fetchone()["id"]
        print(f"[SEED] Using existing user id={user_id}")

    # ── Create dishes ─────────────────────────────────────────────────────────
    dish_ids = []
    for dish_name, category, sale_price, cost_price, *_ in DISHES:
        try:
            did = add_dish(user_id, dish_name, category,
                           float(sale_price), float(cost_price))
        except Exception:
            from database import get_conn
            with get_conn() as conn:
                did = conn.execute(
                    "SELECT id FROM dishes WHERE user_id=? AND dish_name=?",
                    (user_id, dish_name)
                ).fetchone()["id"]
        dish_ids.append(did)
    print(f"[SEED] {len(dish_ids)} dishes ready")

    # ── Generate 90 days of sales ─────────────────────────────────────────────
    start = date.today() - timedelta(days=90)
    for day_offset in range(90):
        sale_date = (start + timedelta(days=day_offset)).isoformat()
        day_of_week = (start + timedelta(days=day_offset)).weekday()
        is_weekend  = day_of_week >= 5

        # Festival boost  (simulate a big weekend every ~3 weeks)
        festival_boost = 1.4 if (day_offset % 21 in [19, 20]) else 1.0
        # Seasonal trend (gradual revenue growth over time)
        trend = 1 + day_offset * 0.002

        for (dish_name, _, sale_price, cost_price, wd_demand, we_demand), dish_id \
                in zip(DISHES, dish_ids):

            base_qty = we_demand if is_weekend else wd_demand
            noise    = np.random.normal(1.0, 0.15)
            qty      = max(0, int(base_qty * noise * festival_boost * trend))

            if qty == 0:
                continue

            revenue = round(qty * sale_price * np.random.uniform(0.95, 1.05), 2)
            profit  = round(qty * (sale_price - cost_price) * np.random.uniform(0.93, 1.07), 2)

            record_dish_sale(user_id, dish_id, sale_date, qty, revenue, profit)

        # Rebuild summary for this date
        rebuild_daily_summary(user_id)

    print("[SEED] 90 days of sales data generated")
    return user_id


if __name__ == "__main__":
    user_id = generate_demo_data()

    print("\n[ML] Training model …")
    metrics = train_model(user_id)
    print(f"[ML] Training result: {metrics}")

    print("\n[ML] Predicting next day …")
    pred = predict_next_day(user_id)
    print(f"[ML] Prediction: {pred}")
