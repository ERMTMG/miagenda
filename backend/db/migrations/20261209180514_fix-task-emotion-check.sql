-- migrate:up
ALTER TABLE ma_student_tasks 
    DROP CONSTRAINT ma_student_tasks_check_completion;

ALTER TABLE ma_student_tasks 
    ADD CONSTRAINT ma_student_tasks_check_completion
    CHECK (completed = 1 OR completion_emotion IS NULL);

-- migrate:down
ALTER TABLE ma_student_tasks 
    DROP CONSTRAINT ma_student_tasks_check_completion;

ALTER TABLE ma_student_tasks 
    ADD CONSTRAINT ma_student_tasks_check_completion
    CHECK (completed = 0 OR completion_emotion IS NULL);
