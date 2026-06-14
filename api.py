"""
api.py
======
Flask REST API for the Profit Predictor.

Endpoints
---------
GET  /api/users                      – list all users
POST /api/users                      – create user
GET  /api/users/<id>/dishes          – list dishes
POST /api/users/<id>/dishes          – add dish
POST /api/users/<id>/sales           – record a dish sale
POST /api/users/<id>/rebuild         – re-aggregate daily summary
POST /api/users/<id>/train           – train / retrain ML model
GET  /api/users/<id>/predict         – predict next day profit
GET  /api/users/<id>/history         – fetch summary history
GET  /api/users/<id>/feature-importance  – top ML feature importances
"""

from flask import Flask, jsonify, request
from flask_cors import CORS

from database import (
    init_db, add_user, add_dish, get_dishes,
    record_dish_sale, rebuild_daily_summary,
    get_summary_history, get_all_users, get_conn
)
from ml_model import train_model, predict_next_day, get_feature_importance

app = Flask(__name__)
CORS(app)
init_db()


# ── helpers ───────────────────────────────────────────────────────────────────
def ok(data=None, **kw):
    payload = {"status": "ok"}
    if data is not None:
        payload["data"] = data
    payload.update(kw)
    return jsonify(payload)

def err(msg, code=400):
    return jsonify({"status": "error", "message": msg}), code


# ── Users ─────────────────────────────────────────────────────────────────────
@app.route("/api/users", methods=["GET"])
def list_users():
    return ok(get_all_users())

@app.route("/api/users", methods=["POST"])
def create_user():
    body = request.json or {}
    for field in ("username", "email"):
        if not body.get(field):
            return err(f"'{field}' is required")
    try:
        uid = add_user(body["username"], body["email"],
                       body.get("restaurant", "My Restaurant"))
        return ok({"user_id": uid}), 201
    except Exception as e:
        return err(str(e))

@app.route("/api/users/by-email/<string:email>", methods=["GET"])
def get_user_by_email(email):
    """Look up a user by email address – used by the Flutter app."""
    with get_conn() as conn:
        row = conn.execute(
            "SELECT * FROM users WHERE email = ?", (email,)
        ).fetchone()
    if row is None:
        return err("User not found", 404)
    return ok(dict(row))



# ── Dishes ────────────────────────────────────────────────────────────────────
@app.route("/api/users/<int:uid>/dishes", methods=["GET"])
def list_dishes(uid):
    return ok(get_dishes(uid))

@app.route("/api/users/<int:uid>/dishes", methods=["POST"])
def create_dish(uid):
    body = request.json or {}
    for field in ("dish_name", "base_price", "cost_price"):
        if body.get(field) is None:
            return err(f"'{field}' is required")
    try:
        did = add_dish(uid, body["dish_name"],
                       body.get("category", "Main"),
                       float(body["base_price"]),
                       float(body["cost_price"]))
        return ok({"dish_id": did}), 201
    except Exception as e:
        return err(str(e))


# ── Sales ─────────────────────────────────────────────────────────────────────
@app.route("/api/users/<int:uid>/sales", methods=["POST"])
def record_sale(uid):
    body = request.json or {}
    for field in ("dish_id", "sale_date", "quantity_sold", "revenue", "profit"):
        if body.get(field) is None:
            return err(f"'{field}' is required")
    record_dish_sale(uid, body["dish_id"], body["sale_date"],
                     int(body["quantity_sold"]),
                     float(body["revenue"]),
                     float(body["profit"]))
    rebuild_daily_summary(uid)
    return ok({"message": "Sale recorded and summary updated"})

@app.route("/api/users/<int:uid>/rebuild", methods=["POST"])
def rebuild(uid):
    rebuild_daily_summary(uid)
    return ok({"message": "Daily summary rebuilt"})


# ── ML ────────────────────────────────────────────────────────────────────────
@app.route("/api/users/<int:uid>/train", methods=["POST"])
def train(uid):
    result = train_model(uid)
    if result.get("status") == "error":
        return err(result["message"])
    return ok(result)

@app.route("/api/users/<int:uid>/predict", methods=["GET"])
def predict(uid):
    result = predict_next_day(uid)
    if result.get("status") == "error":
        return err(result["message"])
    return ok(result)

@app.route("/api/users/<int:uid>/feature-importance", methods=["GET"])
def feature_imp(uid):
    return ok(get_feature_importance())


# ── History ───────────────────────────────────────────────────────────────────
@app.route("/api/users/<int:uid>/history", methods=["GET"])
def history(uid):
    limit = int(request.args.get("limit", 30))
    return ok(get_summary_history(uid, limit=limit))


if __name__ == "__main__":
    print("Starting Profit Predictor API on http://localhost:5000")
    app.run(debug=True, port=5000)
