-- migrate:up
CREATE TABLE ma_student_config (
    student_id INT NOT NULL,
    font_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL,
    button_size ENUM('xs', 's', 'm', 'l', 'xl') NOT NULL,
    representation_mode ENUM('txt', 'pictogram') NOT NULL,
    task_time_view ENUM('timer', 'progressbar', 'none') NOT NULL,
    -- TODO: poner opciones propiamente dichas, todavía no se sabe cuáles van a ser los presets
    button_position INT NOT NULL, 
    theme ENUM('light', 'dark') NOT NULL,
    theme_color ENUM('blue', 'red', 'green', 'orange', 'purple'), -- hacen falta más colores?
    alternate_profile_picture MEDIUMBLOB,

    FOREIGN KEY (student_id) REFERENCES ma_students(user_id)
);

-- migrate:down
DROP TABLE ma_student_config;
