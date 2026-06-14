"""
ml_model.py
===========
Feature engineering + model training for next-day profit prediction.

Model Pipeline
--------------
Features (decided by the system, not the user):
  Temporal   – day_of_week, day_of_month, month, is_weekend, is_month_end,
               quarter
  Lag        – profit_lag_{1,2,3,7,14}, revenue_lag_{1,2,3,7}
  Rolling    – profit_roll_mean_{7,14,30}, profit_roll_std_7,
               revenue_roll_mean_{7,14}, revenue_roll_std_7
  Derived    – profit_margin, revenue_trend_3d, profit_trend_3d,
               orders_roll_mean_7, dishes_sold_lag1
  Interaction– revenue_x_margin, weekend_x_revenue

Estimator  : GradientBoostingRegressor (primary)
             + RandomForestRegressor   (secondary – used in ensemble)
Ensemble   : simple average of the two predictions
Persistence: model saved to  models/profit_model.joblib
"""

import os
import json
import joblib
import numpy as np
import pandas as pd
from datetime import datetime, timedelta

from sklearn.ensemble import GradientBoostingRegressor, RandomForestRegressor
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import TimeSeriesSplit, cross_val_score
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score

from database import get_summary_history, save_prediction, DB_PATH

MODEL_DIR = "models"
MODEL_PATH = os.path.join(MODEL_DIR, "profit_model.joblib")
MODEL_VERSION = "v1.0"
MIN_ROWS_TO_TRAIN = 14   # need at least 14 days of history


# ─────────────────────────────────────────────
# Feature engineering
# ─────────────────────────────────────────────

def build_features(df: pd.DataFrame) -> pd.DataFrame:
    """
    Input : DataFrame with columns
            [summary_date, total_revenue, total_profit, dishes_sold, orders_count]
            sorted ascending by date.
    Output: DataFrame with ML features + target column 'target_profit'.
    """
    df = df.copy().sort_values("summary_date").reset_index(drop=True)
    df["summary_date"] = pd.to_datetime(df["summary_date"])

    # ── Temporal ──────────────────────────────────────────────
    df["day_of_week"]  = df["summary_date"].dt.dayofweek        # 0=Mon
    df["day_of_month"] = df["summary_date"].dt.day
    df["month"]        = df["summary_date"].dt.month
    df["quarter"]      = df["summary_date"].dt.quarter
    df["is_weekend"]   = (df["day_of_week"] >= 5).astype(int)
    df["is_month_end"] = df["summary_date"].dt.is_month_end.astype(int)

    # ── Lag features ──────────────────────────────────────────
    for lag in [1, 2, 3, 7, 14]:
        df[f"profit_lag_{lag}"]  = df["total_profit"].shift(lag)
    for lag in [1, 2, 3, 7]:
        df[f"revenue_lag_{lag}"] = df["total_revenue"].shift(lag)

    # ── Rolling statistics ────────────────────────────────────
    for window in [7, 14, 30]:
        df[f"profit_roll_mean_{window}"] = (
            df["total_profit"].shift(1).rolling(window, min_periods=3).mean()
        )
    df["profit_roll_std_7"] = (
        df["total_profit"].shift(1).rolling(7, min_periods=3).std()
    )
    for window in [7, 14]:
        df[f"revenue_roll_mean_{window}"] = (
            df["total_revenue"].shift(1).rolling(window, min_periods=3).mean()
        )
    df["revenue_roll_std_7"] = (
        df["total_revenue"].shift(1).rolling(7, min_periods=3).std()
    )
    df["orders_roll_mean_7"] = (
        df["orders_count"].shift(1).rolling(7, min_periods=3).mean()
    )

    # ── Derived / ratio features ──────────────────────────────
    df["profit_margin"]     = df["total_profit"] / (df["total_revenue"] + 1e-9)
    df["revenue_trend_3d"]  = df["total_revenue"].diff(3)
    df["profit_trend_3d"]   = df["total_profit"].diff(3)
    df["dishes_sold_lag1"]  = df["dishes_sold"].shift(1)

    # ── Interaction features ──────────────────────────────────
    df["revenue_x_margin"]  = df["revenue_lag_1"] * df["profit_margin"].shift(1)
    df["weekend_x_revenue"] = df["is_weekend"] * df["revenue_lag_1"]

    # ── Target: NEXT day's profit ──────────────────────────────
    df["target_profit"] = df["total_profit"].shift(-1)

    return df


FEATURE_COLS = [
    "day_of_week", "day_of_month", "month", "quarter",
    "is_weekend", "is_month_end",
    "profit_lag_1", "profit_lag_2", "profit_lag_3", "profit_lag_7", "profit_lag_14",
    "revenue_lag_1", "revenue_lag_2", "revenue_lag_3", "revenue_lag_7",
    "profit_roll_mean_7", "profit_roll_mean_14", "profit_roll_mean_30",
    "profit_roll_std_7",
    "revenue_roll_mean_7", "revenue_roll_mean_14", "revenue_roll_std_7",
    "orders_roll_mean_7",
    "profit_margin", "revenue_trend_3d", "profit_trend_3d",
    "dishes_sold_lag1",
    "revenue_x_margin", "weekend_x_revenue",
]


# ─────────────────────────────────────────────
# Model training
# ─────────────────────────────────────────────

def train_model(user_id: int, db_path: str = DB_PATH) -> dict:
    """
    Pull history from DB, engineer features, train & save an ensemble model.
    Returns a dict with evaluation metrics.
    """
    os.makedirs(MODEL_DIR, exist_ok=True)

    # ── Load data ─────────────────────────────────────────────
    history = get_summary_history(user_id, limit=365, db_path=db_path)
    if len(history) < MIN_ROWS_TO_TRAIN:
        return {
            "status": "error",
            "message": f"Need at least {MIN_ROWS_TO_TRAIN} days of data "
                       f"(have {len(history)})."
        }

    df = pd.DataFrame(history)[
        ["summary_date", "total_revenue", "total_profit",
         "dishes_sold", "orders_count"]
    ]

    df_feat = build_features(df)
    df_feat = df_feat.dropna(subset=FEATURE_COLS + ["target_profit"])

    X = df_feat[FEATURE_COLS].values
    y = df_feat["target_profit"].values

    # ── Models ────────────────────────────────────────────────
    gb = Pipeline([
        ("scaler", StandardScaler()),
        ("model", GradientBoostingRegressor(
            n_estimators=200, max_depth=4, learning_rate=0.05,
            subsample=0.8, min_samples_leaf=3, random_state=42
        ))
    ])
    rf = Pipeline([
        ("scaler", StandardScaler()),
        ("model", RandomForestRegressor(
            n_estimators=200, max_depth=8, min_samples_leaf=3,
            random_state=42, n_jobs=-1
        ))
    ])

    # ── Time-series cross-validation ─────────────────────────
    tscv = TimeSeriesSplit(n_splits=min(5, len(X) // 5))

    gb_scores = cross_val_score(gb, X, y, cv=tscv, scoring="r2")
    rf_scores = cross_val_score(rf, X, y, cv=tscv, scoring="r2")

    # ── Fit on all data ───────────────────────────────────────
    gb.fit(X, y)
    rf.fit(X, y)

    # ── In-sample evaluation ──────────────────────────────────
    y_pred_gb = gb.predict(X)
    y_pred_rf = rf.predict(X)
    y_pred    = (y_pred_gb + y_pred_rf) / 2

    mae  = mean_absolute_error(y, y_pred)
    rmse = np.sqrt(mean_squared_error(y, y_pred))
    r2   = r2_score(y, y_pred)

    # ── Feature importance (from GB) ─────────────────────────
    importances = dict(zip(
        FEATURE_COLS,
        gb.named_steps["model"].feature_importances_.tolist()
    ))
    top_features = sorted(importances.items(), key=lambda x: x[1], reverse=True)[:10]

    # ── Persist ───────────────────────────────────────────────
    bundle = {
        "gb": gb, "rf": rf,
        "feature_cols": FEATURE_COLS,
        "user_id": user_id,
        "trained_at": datetime.now().isoformat(),
        "version": MODEL_VERSION,
        "n_samples": len(X),
    }
    joblib.dump(bundle, MODEL_PATH)

    return {
        "status": "ok",
        "n_samples": len(X),
        "mae": round(mae, 2),
        "rmse": round(rmse, 2),
        "r2": round(r2, 4),
        "cv_r2_gb": round(float(np.mean(gb_scores)), 4),
        "cv_r2_rf": round(float(np.mean(rf_scores)), 4),
        "top_features": top_features,
        "model_version": MODEL_VERSION,
    }


# ─────────────────────────────────────────────
# Prediction
# ─────────────────────────────────────────────

def predict_next_day(user_id: int, db_path: str = DB_PATH) -> dict:
    """
    Load saved model, build feature row from the most recent history,
    return a prediction dict and persist it to DB.
    """
    if not os.path.exists(MODEL_PATH):
        return {"status": "error", "message": "No trained model found. Train first."}

    bundle = joblib.load(MODEL_PATH)
    gb, rf = bundle["gb"], bundle["rf"]

    history = get_summary_history(user_id, limit=60, db_path=db_path)
    if not history:
        return {"status": "error", "message": "No historical data for this user."}

    df = pd.DataFrame(history)[
        ["summary_date", "total_revenue", "total_profit",
         "dishes_sold", "orders_count"]
    ].sort_values("summary_date")

    df_feat = build_features(df)
    last_row = df_feat.iloc[-1]

    # Check we have enough lag data
    missing = [c for c in FEATURE_COLS if pd.isna(last_row[c])]
    if missing:
        # Fill missing lags with rolling mean as fallback
        for col in missing:
            df_feat[col] = df_feat[col].fillna(df_feat[col].mean())
        last_row = df_feat.iloc[-1]

    X_pred = last_row[FEATURE_COLS].values.reshape(1, -1)

    pred_gb  = float(gb.predict(X_pred)[0])
    pred_rf  = float(rf.predict(X_pred)[0])
    pred_avg = (pred_gb + pred_rf) / 2

    # Confidence interval: ±1 std of recent residuals approximation
    recent_profits = df["total_profit"].tail(7).values
    std = float(np.std(recent_profits)) if len(recent_profits) > 1 else 0
    ci_low  = round(max(0, pred_avg - std), 2)
    ci_high = round(pred_avg + std, 2)

    last_date  = pd.Timestamp(df["summary_date"].iloc[-1])
    next_date  = (last_date + timedelta(days=1)).date().isoformat()
    from_date  = last_date.date().isoformat()

    save_prediction(
        user_id, from_date, next_date,
        round(pred_avg, 2), MODEL_VERSION, db_path
    )

    return {
        "status": "ok",
        "prediction_for": next_date,
        "predicted_profit": round(pred_avg, 2),
        "confidence_interval": [ci_low, ci_high],
        "model_gb": round(pred_gb, 2),
        "model_rf": round(pred_rf, 2),
        "last_actual_profit": round(float(df["total_profit"].iloc[-1]), 2),
        "last_actual_revenue": round(float(df["total_revenue"].iloc[-1]), 2),
        "model_version": bundle["version"],
    }


def get_feature_importance(top_n: int = 10) -> list[dict]:
    if not os.path.exists(MODEL_PATH):
        return []
    bundle = joblib.load(MODEL_PATH)
    gb = bundle["gb"]
    importances = gb.named_steps["model"].feature_importances_
    items = sorted(
        zip(FEATURE_COLS, importances.tolist()),
        key=lambda x: x[1], reverse=True
    )[:top_n]
    return [{"feature": k, "importance": round(v, 4)} for k, v in items]
