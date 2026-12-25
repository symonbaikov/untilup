-- On-device SQLite schema, version 9: the first break is at the start of the day, no longer an interval later.
-- Runs after schema-v8.sql, as the ninth GRDB migration, unchanged.

-- A short day has a break now. SQLite cannot change a CHECK, so the table is made again.
CREATE TABLE schedule_v9 (
  id               TEXT PRIMARY KEY NOT NULL,
  singleton        INTEGER NOT NULL DEFAULT 1 CHECK (singleton = 1),
  work_days        INTEGER NOT NULL CHECK (work_days BETWEEN 1 AND 127), -- bit 0 = Monday
  start_minute     INTEGER NOT NULL CHECK (start_minute BETWEEN 0 AND 1439),
  end_minute       INTEGER NOT NULL CHECK (end_minute BETWEEN 1 AND 1440),
  interval_min     INTEGER NOT NULL CHECK (interval_min IN (20, 30, 45, 60)),
  mission          TEXT    NOT NULL CHECK (mission IN ('squats', 'pushups', 'both', 'walk')),
  enabled          INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
  created_at       INTEGER NOT NULL,
  updated_at       INTEGER NOT NULL,
  starts_at        INTEGER,
  waits_for_events INTEGER NOT NULL DEFAULT 0 CHECK (waits_for_events IN (0, 1)),
  hides_streaks    INTEGER NOT NULL DEFAULT 0 CHECK (hides_streaks IN (0, 1)),
  freezes_from     TEXT CHECK (freezes_from GLOB '????-??-??'),
  freezes_shown    INTEGER NOT NULL DEFAULT 0 CHECK (freezes_shown >= 0),
  hides_boar       INTEGER NOT NULL DEFAULT 0 CHECK (hides_boar IN (0, 1)),
  -- No overnight hours.
  CHECK (end_minute > start_minute)
);
INSERT INTO schedule_v9
SELECT id, singleton, work_days, start_minute, end_minute, interval_min, mission, enabled, created_at, updated_at,
  starts_at, waits_for_events, hides_streaks, freezes_from, freezes_shown, hides_boar FROM schedule;
DROP TABLE schedule;
ALTER TABLE schedule_v9 RENAME TO schedule;
CREATE UNIQUE INDEX schedule_singleton ON schedule (singleton);
