-- migrate:up
ALTER TABLE ma_tasks
    DROP COLUMN description_mode,
    DROP COLUMN task_description; 

-- migrate:down
ALTER TABLE ma_tasks
    ADD COLUMN description_mode ENUM('txt', 'pictogram', 'audio') NOT NULL DEFAULT 'txt',
    ADD COLUMN task_description MEDIUMBLOB DEFAULT NULL;
