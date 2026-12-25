-- On-device SQLite schema, version 10: the user chooses how many reps, and breaks can take turns.
-- Runs after schema-v9.sql, as the tenth GRDB migration, unchanged.

-- SQLite cannot change a CHECK, so the table is made again. Who has a schedule keeps it, with ten reps.
CREATE TABLE schedule_v10 (
  id               TEXT PRIMARY KEY NOT NULL,
  singleton        INTEGER NOT NULL DEFAULT 1 CHECK (singleton = 1),
  work_days        INTEGER NOT NULL CHECK (work_days BETWEEN 1 AND 127), -- bit 0 = Monday
  start_minute     INTEGER NOT NULL CHECK (start_minute BETWEEN 0 AND 1439),
  end_minute       INTEGER NOT NULL CHECK (end_minute BETWEEN 1 AND 1440),
  interval_min     INTEGER NOT NULL CHECK (interval_min IN (20, 30, 45, 60)),
  mission          TEXT    NOT NULL CHECK (mission IN ('squats', 'pushups', 'both', 'walk', 'turns')),
  enabled          INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
  created_at       INTEGER NOT NULL,
  updated_at       INTEGER NOT NULL,
  starts_at        INTEGER,
  waits_for_events INTEGER NOT NULL DEFAULT 0 CHECK (waits_for_events IN (0, 1)),
  hides_streaks    INTEGER NOT NULL DEFAULT 0 CHECK (hides_streaks IN (0, 1)),
  freezes_from     TEXT CHECK (freezes_from GLOB '????-??-??'),
  freezes_shown    INTEGER NOT NULL DEFAULT 0 CHECK (freezes_shown >= 0),
  hides_boar       INTEGER NOT NULL DEFAULT 0 CHECK (hides_boar IN (0, 1)),
  squat_reps       INTEGER NOT NULL DEFAULT 10 CHECK (squat_reps IN (5, 10, 15, 20)),
  pushup_reps      INTEGER NOT NULL DEFAULT 10 CHECK (pushup_reps IN (5, 10, 15, 20)),
  -- What takes turns: 1 squats, 2 push-ups, 4 a walk. Kept while the mission is another one.
  turns            INTEGER NOT NULL DEFAULT 7 CHECK (turns BETWEEN 0 AND 7),
  -- No overnight hours.
  CHECK (end_minute > start_minute),
  -- One alone cannot take turns.
  CHECK (mission <> 'turns' OR turns IN (3, 5, 6, 7))
);
INSERT INTO schedule_v10 (id, singleton, work_days, start_minute, end_minute, interval_min, mission, enabled, created_at, updated_at,
  starts_at, waits_for_events, hides_streaks, freezes_from, freezes_shown, hides_boar)
SELECT id, singleton, work_days, start_minute, end_minute, interval_min, mission, enabled, created_at, updated_at,
  starts_at, waits_for_events, hides_streaks, freezes_from, freezes_shown, hides_boar FROM schedule;
DROP TABLE schedule;
ALTER TABLE schedule_v10 RENAME TO schedule;
CREATE UNIQUE INDEX schedule_singleton ON schedule (singleton);
