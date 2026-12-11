import os
import pandas as pd
import streamlit as st
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

st.set_page_config(page_title="F1 Ground-Effect Era Explorer (2022–2025)", layout="wide")


# --- Database Connection ---
@st.cache_resource
def get_engine():
    url = URL.create(
        drivername="mysql+pymysql",
        username="root",
        password=os.getenv("MYSQL_PASSWORD", "DLVbruins!#05"),
        host="localhost",
        port=3306,
        database="f1",
    )
    return create_engine(url)


@st.cache_data(ttl=600)
def run_query(sql: str, params: dict | None = None) -> pd.DataFrame:
    engine = get_engine()
    with engine.connect() as conn:
        return pd.read_sql(text(sql), conn, params=params or {})


# --- Dropdown Metadata Helpers ---
def get_all_grand_prix() -> list[str]:
    df = run_query("SELECT DISTINCT grand_prix FROM Sessions ORDER BY grand_prix;")
    return df["grand_prix"].tolist()


def get_years_for_gp(gp: str) -> list[int]:
    df = run_query(
        "SELECT DISTINCT year FROM Sessions WHERE grand_prix = :gp ORDER BY year DESC;",
        {"gp": gp},
    )
    return df["year"].tolist()


def get_drivers_for_session(gp: str, year: int) -> list[str]:
    df = run_query(
        """
        SELECT DISTINCT d.abbreviation
        FROM Laps l
        JOIN Sessions s ON l.session_id = s.session_id
        JOIN Drivers d  ON l.driver_id = d.driver_id
        WHERE s.grand_prix = :gp
          AND s.year = :year
        ORDER BY d.abbreviation;
        """,
        {"gp": gp, "year": year},
    )
    return df["abbreviation"].tolist()


# --- App Header & Main Selector ---
st.title("Formula 1 Database Explorer (2022–2025)")

INVESTIGATIONS = [
    "1. Wet vs. Dry Average Lap Times (Year-by-Year)",
    "2. Lap Time Trend by Tire Age (Driver Stints)",
    "3. Average Positions Gained (Top 10 vs. Outside Top 10)",
    "4. Top 3 Drivers by Average Top Speed",
]

choice = st.selectbox("Select an investigation", INVESTIGATIONS)
st.divider()

all_gps = get_all_grand_prix()

# ==============================================================================
# 1. WET VS. DRY LAP TIMES (YEAR-BY-YEAR)
# ==============================================================================
if choice == INVESTIGATIONS[0]:
    default_idx = next((i for i, gp in enumerate(all_gps) if "Paulo" in gp), 0)
    selected_gp = st.selectbox("Grand Prix", all_gps, index=default_idx)

    sql = """
    WITH rain_conditions AS (
        SELECT
            s.year,
            l.lap_id,
            l.lap_time_ms,
            (
                SELECT w.rainfall_flag
                FROM Weather w
                WHERE w.session_id = l.session_id
                  AND w.timestamp <= l.lap_start_time
                ORDER BY w.timestamp DESC
                LIMIT 1
            ) AS is_raining
        FROM Laps l
        JOIN Sessions s ON l.session_id = s.session_id
        WHERE s.grand_prix = :gp
          AND s.year BETWEEN 2022 AND 2025
          AND l.lap_time_ms IS NOT NULL
          AND l.lap_start_time IS NOT NULL
    )
    SELECT
        year,
        COUNT(CASE WHEN is_raining = 1 THEN 1 END) AS wet_laps,
        ROUND(AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) / 1000.0, 3) AS avg_wet_lap_sec,
        COUNT(CASE WHEN is_raining = 0 THEN 1 END) AS dry_laps,
        ROUND(AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END) / 1000.0, 3) AS avg_dry_lap_sec,
        ROUND(
            (AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) -
             AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END)) / 1000.0,
            3
        ) AS wet_minus_dry_sec
    FROM rain_conditions
    GROUP BY year
    ORDER BY year;
    """

    df = run_query(sql, {"gp": selected_gp})
    st.subheader(f"{selected_gp} — Wet vs. Dry Lap Times (2022–2025)")
    st.dataframe(df, width="stretch", hide_index=True)

# ==============================================================================
# 2. TIRE AGE VS. LAP TIME TREND
# ==============================================================================
elif choice == INVESTIGATIONS[1]:
    col1, col2, col3 = st.columns(3)

    with col1:
        default_gp = all_gps.index("Azerbaijan Grand Prix") if "Azerbaijan Grand Prix" in all_gps else 0
        selected_gp = st.selectbox("Grand Prix", all_gps, index=default_gp)

    years = get_years_for_gp(selected_gp)
    with col2:
        default_yr = years.index(2024) if 2024 in years else 0
        selected_year = st.selectbox("Year", years, index=default_yr)

    drivers = get_drivers_for_session(selected_gp, selected_year)
    with col3:
        default_drv = drivers.index("LEC") if "LEC" in drivers else 0
        selected_driver = st.selectbox("Driver", drivers, index=default_drv)

    sql = """
    SELECT
        l.stint_number,
        l.tyre_compound,
        l.tyre_age,
        ROUND(l.lap_time_ms / 1000.0, 3) AS lap_time_sec,
        ROUND(
            (l.lap_time_ms - LAG(l.lap_time_ms) OVER (
                PARTITION BY l.stint_number ORDER BY l.tyre_age
            )) / 1000.0,
            3
        ) AS diff_prev_lap_sec
    FROM Laps l
    JOIN Sessions s ON l.session_id = s.session_id
    JOIN Drivers d  ON l.driver_id = d.driver_id
    WHERE s.year = :year
      AND s.grand_prix = :gp
      AND d.abbreviation = :driver
      AND l.lap_time_ms IS NOT NULL
    ORDER BY l.stint_number ASC, l.tyre_age ASC;
    """

    df = run_query(sql, {"gp": selected_gp, "year": selected_year, "driver": selected_driver})
    st.subheader(f"{selected_driver} — {selected_year} {selected_gp} Stint Progression")
    st.dataframe(df, width="stretch", hide_index=True)

# ==============================================================================
# 3. AVERAGE POSITIONS GAINED (TOP 10 VS. OUTSIDE TOP 10)
# ==============================================================================
elif choice == INVESTIGATIONS[2]:
    col1, col2 = st.columns(2)

    with col1:
        default_gp = all_gps.index("Las Vegas Grand Prix") if "Las Vegas Grand Prix" in all_gps else 0
        selected_gp = st.selectbox("Grand Prix", all_gps, index=default_gp)

    years = get_years_for_gp(selected_gp)
    with col2:
        default_yr = years.index(2025) if 2025 in years else 0
        selected_year = st.selectbox("Year", years, index=default_yr)

    exclude_dnf = st.checkbox("Exclude DNFs & DSQs", value=False)
    status_filter = "AND r.status IN ('Finished', 'Lapped')" if exclude_dnf else ""

    sql = f"""
    SELECT
        CASE
            WHEN r.starting_grid <= 10 THEN 'Inside Top 10'
            ELSE 'Outside Top 10'
        END AS pos_bucket,
        COUNT(*) AS driver_count,
        ROUND(AVG(CAST(r.starting_grid AS SIGNED) - CAST(r.finishing_pos AS SIGNED)), 1) AS avg_positions_gained
    FROM Results r
    JOIN Sessions s ON r.session_id = s.session_id
    WHERE s.year = :year
      AND s.grand_prix = :gp
      AND r.finishing_pos IS NOT NULL
      {status_filter}
    GROUP BY pos_bucket;
    """

    df = run_query(sql, {"gp": selected_gp, "year": selected_year})
    st.subheader(f"{selected_year} {selected_gp} — Average Positions Gained")
    st.dataframe(df, width="stretch", hide_index=True)

# ==============================================================================
# 4. TOP 3 DRIVERS BY AVERAGE TOP SPEED
# ==============================================================================
elif choice == INVESTIGATIONS[3]:
    scope = st.selectbox(
        "Scope",
        [
            "All Grand Prix — All Years",
            "Specific Grand Prix — All Years",
            "Specific Grand Prix — Specific Year",
        ],
    )

    params = {}
    where_clauses = []

    if scope == "Specific Grand Prix — All Years":
        selected_gp = st.selectbox("Grand Prix", all_gps)
        where_clauses.append("s.grand_prix = :gp")
        params["gp"] = selected_gp
        subtitle = f"{selected_gp} (All Years)"

    elif scope == "Specific Grand Prix — Specific Year":
        col1, col2 = st.columns(2)
        with col1:
            selected_gp = st.selectbox("Grand Prix", all_gps)
        years = get_years_for_gp(selected_gp)
        with col2:
            selected_year = st.selectbox("Year", years)
        where_clauses.append("s.grand_prix = :gp")
        where_clauses.append("s.year = :year")
        params["gp"] = selected_gp
        params["year"] = selected_year
        subtitle = f"{selected_year} {selected_gp}"

    else:
        subtitle = "All Seasons & Races (2022–2025)"

    where_sql = f"WHERE {' AND '.join(where_clauses)}" if where_clauses else ""

    sql = f"""
    WITH top_speeds AS (
        SELECT
            l.session_id,
            l.driver_id,
            MAX(t.speed_kmh) AS max_speed_kmh
        FROM Telemetry t
        JOIN Laps l     ON t.lap_id = l.lap_id
        JOIN Sessions s ON l.session_id = s.session_id
        {where_sql}
        GROUP BY l.session_id, l.driver_id
    )
    SELECT
        d.abbreviation,
        COUNT(*) AS races,
        ROUND(AVG(ts.max_speed_kmh), 2) AS avg_top_speed_kmh
    FROM top_speeds ts
    JOIN Drivers d ON ts.driver_id = d.driver_id
    GROUP BY d.driver_id, d.abbreviation
    ORDER BY avg_top_speed_kmh DESC
    LIMIT 3;
    """

    with st.spinner("Scanning telemetry..."):
        df = run_query(sql, params)

    st.subheader(f"Top 3 Drivers by Average Top Speed — {subtitle}")
    st.dataframe(df, width="stretch", hide_index=True)

with st.expander("View Executed SQL"):
    st.code(sql.strip(), language="sql")