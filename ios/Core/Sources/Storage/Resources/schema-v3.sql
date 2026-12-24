-- On-device SQLite schema, version 3: holds, the calendar, counting by hand and the test alarm.
-- Runs after schema-v2.sql, as the third GRDB migration, unchanged.

-- Two more kinds of one-shot alarm. SQLite cannot change a CHECK, so the table is made again.
-- 'due':  rings when a hold ends, for the break that waited. The break is 'scheduled' till then.
-- 'test': "Ring in one minute" in the settings. Belongs to no break.
CREATE TABLE alarm_registrations_v3 (
  id            TEXT PRIMARY KEY NOT NULL,   -- the AlarmKit alarm UUID
  kind          TEXT NOT NULL CHECK (kind IN ('slot', 'grace', 'due', 'test')),
  minute_of_day INTEGER CHECK (minute_of_day BETWEEN 0 AND 1439),
  work_days     INTEGER CHECK (work_days BETWEEN 1 AND 127),
  break_id      TEXT REFERENCES breaks (id) ON DELETE CASCADE,
  fire_at       INTEGER,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  CHECK (
    (kind = 'slot'  AND minute_of_day IS NOT NULL AND work_days IS NOT NULL
                    AND break_id IS NULL AND fire_at IS NULL)
 OR (kind IN ('grace', 'due') AND break_id IS NOT NULL AND fire_at IS NOT NULL
                    AND minute_of_day IS NULL AND work_days IS NULL)
 OR (kind = 'test'  AND break_id IS NULL AND fire_at IS NOT NULL
                    AND minute_of_day IS NULL AND work_days IS NULL))
);
INSERT INTO alarm_registrations_v3
SELECT id, kind, minute_of_day, work_days, break_id, fire_at, created_at, updated_at FROM alarm_registrations;
DROP TABLE alarm_registrations;
ALTER TABLE alarm_registrations_v3 RENAME TO alarm_registrations;
CREATE INDEX alarm_registrations_break ON alarm_registrations (break_id);
CREATE UNIQUE INDEX alarm_registrations_slot
  ON alarm_registrations (minute_of_day) WHERE kind = 'slot';
-- One alarm waits for a break: the grace alarm takes the place of the due one.
CREATE UNIQUE INDEX alarm_registrations_one ON alarm_registrations (break_id) WHERE break_id IS NOT NULL;
CREATE UNIQUE INDEX alarm_registrations_test ON alarm_registrations (kind) WHERE kind = 'test';

-- The last alarm the user answered. That one rang; one nobody answered leaves no trace.
CREATE TABLE last_answer (
  singleton INTEGER PRIMARY KEY NOT NULL DEFAULT 1 CHECK (singleton = 1),
  at        INTEGER NOT NULL,
  was_test  INTEGER NOT NULL CHECK (was_test IN (0, 1))
);
INSERT INTO last_answer (at, was_test)
SELECT max(scheduled_at), 0 FROM breaks WHERE ring_count > 0 HAVING max(scheduled_at) IS NOT NULL;

-- Of squats_done and pushups_done, how many the user counted and not the camera.
ALTER TABLE breaks ADD COLUMN by_hand INTEGER NOT NULL DEFAULT 0 CHECK (by_hand >= 0);

-- Times in which nothing rings: the user is in a meeting, or the calendar says so.
-- Rows stay when they are over: a slot in one was held, not missed.
CREATE TABLE holds (
  id            TEXT PRIMARY KEY NOT NULL,
  source        TEXT NOT NULL CHECK (source IN ('user', 'calendar')),
  starts_at     INTEGER NOT NULL,
  ends_at       INTEGER NOT NULL,
  -- Slots up to here are held. After ends_at when a break is due at the end, so that the
  -- next slot does not ring right after it.
  covers_until  INTEGER NOT NULL,
  -- A calendar hold the user ended early: when the event itself ends.
  event_ends_at INTEGER,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  CHECK (ends_at >= starts_at),
  CHECK (covers_until >= ends_at)
);
CREATE INDEX holds_covers ON holds (covers_until);

-- "Wait for my meetings" in the settings.
ALTER TABLE schedule ADD COLUMN waits_for_events INTEGER NOT NULL DEFAULT 0 CHECK (waits_for_events IN (0, 1));
