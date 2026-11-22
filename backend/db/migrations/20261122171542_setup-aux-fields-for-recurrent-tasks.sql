-- migrate:up
ALTER TABLE ma_oneshot_tasks 
    ADD COLUMN origin_recurrent_task_id INT DEFAULT NULL,
    ADD CONSTRAINT ma_oneshot_tasks_fk_origin_recurrent_task_id
        FOREIGN KEY (origin_recurrent_task_id) REFERENCES ma_recurrent_tasks (task_id);

CREATE TABLE ma_deleted_generated_tasks(
    recurrent_task_id INT NOT NULL,
    generation_date DATE NOT NULL,
    PRIMARY KEY (recurrent_task_id, generation_date),
    CONSTRAINT ma_deleted_generated_tasks_fk_recurrent_task_id
        FOREIGN KEY (recurrent_task_id) REFERENCES ma_recurrent_tasks (task_id)
);

-- migrate:down
DROP TABLE ma_deleted_generated_tasks;

ALTER TABLE ma_oneshot_tasks
    DROP CONSTRAINT ma_oneshot_tasks_fk_origin_recurrent_task_id,
    DROP COLUMN origin_recurrent_task_id;
