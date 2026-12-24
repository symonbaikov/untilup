-- On-device SQLite schema, version 1 (core loop only).
-- iOS: run as the first GRDB migration, unchanged (SQLite keeps the CHECKs).
-- Testable alone:
--   sqlite3 :memory: < schema-v1.sql
--
-- ids: UUID text. instants: INTEGER, UTC epoch milliseconds.
-- local_date: 'YYYY-MM-DD' in zone_id, fixed when the row is written.
-- No owner column: one user per install. It arrives with accounts and sync.

PRAGMA foreign_keys = ON;

-- One row. Edited from setup and settings.
CREATE TABLE schedule (
  id            TEXT PRIMARY KEY NOT NULL,
  singleton     INTEGER NOT NULL DEFAULT 1 CHECK (singleton = 1),
  work_days     INTEGER NOT NULL CHECK (work_days BETWEEN 1 AND 127), -- bit 0 = Monday
  start_minute  INTEGER NOT NULL CHECK (start_minute BETWEEN 0 AND 1439),
  end_minute    INTEGER NOT NULL CHECK (end_minute BETWEEN 1 AND 1440),
  interval_min  INTEGER NOT NULL CHECK (interval_min IN (20, 30, 45, 60)),
  mission       TEXT    NOT NULL CHECK (mission IN ('squats', 'pushups', 'both')),
  enabled       INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  -- longer than one interval, so a work day has at least one slot.
  -- This also rules out overnight windows in v1.
  CHECK (end_minute - start_minute > interval_min)
);
CREATE UNIQUE INDEX schedule_singleton ON schedule (singleton);

-- One row per break: planned slots and breaks the user starts outside a slot.
CREATE TABLE breaks (
  id              TEXT PRIMARY KEY NOT NULL,
  source          TEXT    NOT NULL CHECK (source IN ('slot', 'manual')),
  scheduled_at    INTEGER NOT NULL,
  local_date      TEXT    NOT NULL CHECK (local_date GLOB '????-??-??'),
  zone_id         TEXT    NOT NULL,
  status          TEXT    NOT NULL DEFAULT 'scheduled' CHECK (status IN
                    ('scheduled', 'ringing', 'mission', 'completed',
                     'busy_skip', 'skipped', 'missed')),
  squats_target   INTEGER NOT NULL CHECK (squats_target >= 0),
  pushups_target  INTEGER NOT NULL CHECK (pushups_target >= 0),
  squats_done     INTEGER NOT NULL DEFAULT 0 CHECK (squats_done >= 0),
  pushups_done    INTEGER NOT NULL DEFAULT 0 CHECK (pushups_done >= 0),
  ring_count      INTEGER NOT NULL DEFAULT 0 CHECK (ring_count >= 0),
  grace_until     INTEGER,
  started_at      INTEGER,
  ended_at        INTEGER,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL,
  CHECK (squats_target + pushups_target > 0),
  CHECK (status <> 'completed'
         OR (squats_done >= squats_target AND pushups_done >= pushups_target)),
  CHECK (status <> 'mission' OR grace_until IS NOT NULL)
);
-- An alarm delivered twice, or a day planned twice, yields one break.
CREATE UNIQUE INDEX breaks_scheduled_at ON breaks (scheduled_at);
CREATE INDEX breaks_local_date ON breaks (local_date, status);
CREATE INDEX breaks_status ON breaks (status, scheduled_at);

-- Medal definitions are a table in code. Only awards are stored.
CREATE TABLE medal_awards (
  id           TEXT PRIMARY KEY NOT NULL,
  medal_code   TEXT    NOT NULL,
  break_id     TEXT REFERENCES breaks (id) ON DELETE SET NULL,
  earned_at    INTEGER NOT NULL,
  created_at   INTEGER NOT NULL,
  updated_at   INTEGER NOT NULL
);
CREATE UNIQUE INDEX medal_awards_code ON medal_awards (medal_code);
CREATE INDEX medal_awards_break ON medal_awards (break_id);

-- iOS only. One row per AlarmKit alarm this app has registered, so a fired
-- alarm (known to us by its AlarmKit UUID) maps back to a slot or a break.
-- 'slot': a weekly repeating alarm, one per minute of the day on the grid,
--         with the schedule's work_days. Survives reboot and force-quit without
--         any app code, so it is registered once per schedule edit.
-- 'grace': a one-shot alarm 90 s out for one break; cancelled and re-set as
--         reps are counted, deleted with its break.
CREATE TABLE alarm_registrations (
  id            TEXT PRIMARY KEY NOT NULL,   -- the AlarmKit alarm UUID
  kind          TEXT NOT NULL CHECK (kind IN ('slot', 'grace')),
  minute_of_day INTEGER CHECK (minute_of_day BETWEEN 0 AND 1439),
  work_days     INTEGER CHECK (work_days BETWEEN 1 AND 127),
  break_id      TEXT REFERENCES breaks (id) ON DELETE CASCADE,
  fire_at       INTEGER,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  CHECK (
    (kind = 'slot'  AND minute_of_day IS NOT NULL AND work_days IS NOT NULL
                    AND break_id IS NULL AND fire_at IS NULL)
 OR (kind = 'grace' AND break_id IS NOT NULL AND fire_at IS NOT NULL
                    AND minute_of_day IS NULL AND work_days IS NULL))
);
CREATE INDEX alarm_registrations_break ON alarm_registrations (break_id);
CREATE UNIQUE INDEX alarm_registrations_slot
  ON alarm_registrations (minute_of_day) WHERE kind = 'slot';
CREATE UNIQUE INDEX alarm_registrations_grace
  ON alarm_registrations (break_id) WHERE kind = 'grace';
