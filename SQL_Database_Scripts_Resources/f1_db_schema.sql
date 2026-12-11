CREATE DATABASE IF NOT EXISTS f1;
USE f1;

-- INITIALIZE SCHEMA --

-- Create Sessions Table
CREATE TABLE Sessions(
    session_id INT AUTO_INCREMENT PRIMARY KEY,
    year SMALLINT NOT NULL,
    grand_prix VARCHAR(100) NOT NULL,
    session_type VARCHAR(20) NOT NULL,
    track_name VARCHAR(50) NOT NULL
);

-- Create Drivers Table
CREATE TABLE Drivers(
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_number TINYINT UNSIGNED, 
    abbreviation VARCHAR(5) NOT NULL UNIQUE,
    team_name VARCHAR (50) NOT NULL
);

-- Create Results Table
CREATE TABLE Results(
    result_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    driver_id INT NOT NULL,
    starting_grid TINYINT UNSIGNED,
    finishing_pos TINYINT UNSIGNED,
    points_scored FLOAT,
    status VARCHAR(50) NOT NULL,
    FOREIGN KEY (session_id) REFERENCES Sessions(session_id),
    FOREIGN KEY (driver_id) REFERENCES Drivers(driver_id)
);
-- Create Weather Table
CREATE TABLE Weather(
    weather_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    timestamp DATETIME NOT NULL,
    air_temp FLOAT,
    track_temp FLOAT,
    rainfall_flag BOOLEAN,
    FOREIGN KEY (session_id) REFERENCES Sessions(session_id)
);
-- Create Laps Table
CREATE TABLE Laps(
    lap_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    driver_id INT NOT NULL,
    lap_number TINYINT UNSIGNED,
    lap_start_time DATETIME,
    lap_time_ms INT,
    tyre_compound VARCHAR(20),
    tyre_age TINYINT UNSIGNED,
    stint_number TINYINT UNSIGNED,
    FOREIGN KEY (session_id) REFERENCES Sessions(session_id),
    FOREIGN KEY (driver_id) REFERENCES Drivers(driver_id)
);
-- Create Telemetry Table
CREATE TABLE Telemetry (
    telemetry_id INT AUTO_INCREMENT PRIMARY KEY,
    lap_id INT NOT NULL,
    distance_meters FLOAT,
    speed_kmh SMALLINT UNSIGNED,
    throttle_pct TINYINT UNSIGNED,
    brake_active BOOLEAN,
    FOREIGN KEY (lap_id) REFERENCES Laps(lap_id)
);