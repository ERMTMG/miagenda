-- migrate:up
ALTER TABLE ma_student_tasks
    ADD COLUMN completion_emotion ENUM('happy', 'bored', 'tired', 'scared', 'angry', 'sad') DEFAULT NULL,
    ADD CONSTRAINT ma_student_tasks_check_completion CHECK (NOT completed OR completion_emotion IS NULL);

-- migrate:down
ALTER TABLE ma_student_tasks
    DROP CONSTRAINT ma_student_tasks_check_completion,
    DROP COLUMN completion_emotion;
