-- migrate:up
ALTER TABLE ma_student_config
    MODIFY COLUMN font_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL DEFAULT 'm',
    MODIFY COLUMN button_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL DEFAULT 'm',
    MODIFY COLUMN representation_mode ENUM('txt', 'pictogram', 'audio') NOT NULL DEFAULT 'txt',
    MODIFY COLUMN task_time_view ENUM('timer', 'progressbar', 'none') NOT NULL DEFAULT 'timer',
    MODIFY COLUMN button_position INT NOT NULL DEFAULT 0, 
    MODIFY COLUMN theme ENUM('light', 'dark') NOT NULL DEFAULT 'light',
    MODIFY COLUMN theme_color ENUM('blue', 'red', 'green', 'orange', 'purple') NOT NULL DEFAULT 'red';

INSERT INTO ma_student_config (student_id) (SELECT user_id FROM ma_students);

-- migrate:down
ALTER TABLE ma_student_config 
    MODIFY COLUMN font_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL,
    MODIFY COLUMN button_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL,
    MODIFY COLUMN representation_mode ENUM('txt', 'pictogram') NOT NULL,
    MODIFY COLUMN task_time_view ENUM('timer', 'progressbar', 'none') NOT NULL,
    MODIFY COLUMN button_position INT NOT NULL, 
    MODIFY COLUMN theme ENUM('light', 'dark') NOT NULL,
    MODIFY COLUMN theme_color ENUM('blue', 'red', 'green', 'orange', 'purple');
