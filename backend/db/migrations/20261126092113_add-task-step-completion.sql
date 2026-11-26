-- migrate:up
ALTER TABLE ma_task_steps 
    ADD COLUMN completed BOOLEAN NOT NULL DEFAULT 0;

-- migrate:down
ALTER TABLE ma_task_steps
    DROP COLUMN completed;

