-- On-device SQLite schema, version 4: walking.
-- Runs after schema-v3.sql, as the fourth GRDB migration, unchanged.
-- SQLite cannot change a CHECK, so both tables are made again. Foreign keys are off while
-- a migration runs, so the rows that point at a break stay.

CREATE TABLE schedule_v4 (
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
  CHECK (end_minute - start_minute > interval_min)
);
INSERT INTO schedule_v4
SELECT id, singleton, work_days, start_minute, end_minute, interval_min, mission, enabled,
  created_at, updated_at, starts_at, waits_for_events FROM schedule;
DROP TABLE schedule;
ALTER TABLE schedule_v4 RENAME TO schedule;
CREATE UNIQUE INDEX schedule_singleton ON schedule (singleton);

CREATE TABLE breaks_v4 (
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
  steps_target    INTEGER NOT NULL DEFAULT 0 CHECK (steps_target >= 0),
  squats_done     INTEGER NOT NULL DEFAULT 0 CHECK (squats_done >= 0),
  pushups_done    INTEGER NOT NULL DEFAULT 0 CHECK (pushups_done >= 0),
  -- Only what the phone counted, also when the user said the walk was done.
  steps_done      INTEGER NOT NULL DEFAULT 0 CHECK (steps_done >= 0),
  -- Of squats_done and pushups_done, how many the user counted and not the camera.
  by_hand         INTEGER NOT NULL DEFAULT 0 CHECK (by_hand >= 0),
  -- "I have walked": the user said so, because the phone did not count the steps.
  walk_by_hand    INTEGER NOT NULL DEFAULT 0 CHECK (walk_by_hand IN (0, 1)),
  ring_count      INTEGER NOT NULL DEFAULT 0 CHECK (ring_count >= 0),
  grace_until     INTEGER,
  -- For a walk, the first answer to its alarm: steps count from here.
  started_at      INTEGER,
  ended_at        INTEGER,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL,
  -- A break is a walk or a set, never both.
  CHECK ((squats_target + pushups_target > 0) <> (steps_target > 0)),
  CHECK (steps_target > 0 OR (steps_done = 0 AND walk_by_hand = 0)),
  CHECK (status <> 'completed'
         OR (squats_done >= squats_target AND pushups_done >= pushups_target
             AND (steps_done >= steps_target OR walk_by_hand = 1))),
  CHECK (status <> 'mission' OR grace_until IS NOT NULL)
);
INSERT INTO breaks_v4
  (id, source, scheduled_at, local_date, zone_id, status, squats_target, pushups_target,
   squats_done, pushups_done, by_hand, ring_count, grace_until, started_at, ended_at,
   created_at, updated_at)
SELECT id, source, scheduled_at, local_date, zone_id, status, squats_target, pushups_target,
   squats_done, pushups_done, by_hand, ring_count, grace_until, started_at, ended_at,
   created_at, updated_at FROM breaks;
DROP TABLE breaks;
ALTER TABLE breaks_v4 RENAME TO breaks;
CREATE UNIQUE INDEX breaks_scheduled_at ON breaks (scheduled_at);
CREATE INDEX breaks_local_date ON breaks (local_date, status);
CREATE INDEX breaks_status ON breaks (status, scheduled_at);
