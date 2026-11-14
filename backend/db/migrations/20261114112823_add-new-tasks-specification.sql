-- migrate:up
ALTER TABLE ma_oneshot_tasks ADD COLUMN completed BOOLEAN NOT NULL DEFAULT 0;

CREATE TABLE ma_task_steps(
    task_id INT NOT NULL,
    step_name VARCHAR(64) NOT NULL,
    relative_begin_time TIME NOT NULL,
    relative_end_time TIME NOT NULL,

    PRIMARY KEY (task_id, step_name),
    CONSTRAINT ma_task_steps_fk_task_id 
        FOREIGN KEY (task_id) REFERENCES ma_tasks (task_id)
);

-- migrate:down

DROP TABLE ma_task_steps;
ALTER TABLE ma_oneshot_tasks DROP COLUMN completed;
