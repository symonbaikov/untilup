-- On-device SQLite schema, version 5: more medals and a softer streak.
-- Runs after schema-v4.sql, as the fifth GRDB migration, unchanged.
--
-- medal_awards stays as it is: a medal for a month or a record has the month or the day in its
-- code, so each is one more row (month_2026-12, best_day_20810).

-- "Show streaks" in the settings, the other way round.
ALTER TABLE schedule ADD COLUMN hides_streaks INTEGER NOT NULL DEFAULT 0 CHECK (hides_streaks IN (0, 1));

-- Of by_hand, how many were squats. Squats add up to a height, push-ups do not.
ALTER TABLE breaks ADD COLUMN squats_by_hand INTEGER NOT NULL DEFAULT 0 CHECK (squats_by_hand >= 0);
-- With both exercises in one break nobody knows which it was: taken as squats, so that no height
-- is given for reps the camera did not count.
UPDATE breaks SET squats_by_hand = min(by_hand, squats_done);
