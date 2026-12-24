-- On-device SQLite schema, version 2: what a change of schedule and time off mean for a day.
-- Runs after schema-v1.sql, as the second GRDB migration, unchanged.
--
-- Streaks are worked out from the rows each time, so these facts are stored: the schedule
-- of today says nothing about the days before it.

-- Breaks of the schedule begin after this instant. Set to the next midnight when the
-- schedule changes on a finished day. NULL: they began when it was saved.
ALTER TABLE schedule ADD COLUMN starts_at INTEGER;

-- The last time the hours changed, or time off ended, with breaks still left that day.
-- Finishing the breaks after it is enough for the day to count.
CREATE TABLE day_restarts (
  local_date   TEXT PRIMARY KEY NOT NULL CHECK (local_date GLOB '????-??-??'),
  restarted_at INTEGER NOT NULL
);

-- One row per stretch of time off. The open one has no end.
CREATE TABLE time_off (
  id         TEXT PRIMARY KEY NOT NULL,
  started_at INTEGER NOT NULL,
  start_date TEXT NOT NULL CHECK (start_date GLOB '????-??-??'),
  ended_at   INTEGER,
  end_date   TEXT CHECK (end_date GLOB '????-??-??'),
  CHECK ((ended_at IS NULL) = (end_date IS NULL))
);
CREATE UNIQUE INDEX time_off_open ON time_off ((ended_at IS NULL)) WHERE ended_at IS NULL;

-- Version 1 had only a switch.
INSERT INTO time_off (id, started_at, start_date)
SELECT id, updated_at, date(updated_at / 1000, 'unixepoch', 'localtime') FROM schedule WHERE enabled = 0;
