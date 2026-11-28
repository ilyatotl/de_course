CREATE DATABASE IF NOT EXISTS catalog ENGINE = Atomic;

CREATE TABLE IF NOT EXISTS catalog.inflation (
    country_code FixedString(3),
    country_name String,
    year UInt16,
    inflation_pct Nullable(Float64)
) ENGINE = MergeTree ORDER BY (country_code, year);
