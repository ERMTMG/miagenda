-- migrate:up
DROP TABLE IF EXISTS ma_alternate_tasks;
DROP TABLE IF EXISTS ma_deleted_generated_tasks;
DROP TABLE IF EXISTS ma_task_steps;
DROP TABLE IF EXISTS ma_oneshot_tasks;
DROP TABLE IF EXISTS ma_recurrent_tasks;
DROP TABLE IF EXISTS ma_tasks;

CREATE TABLE IF NOT EXISTS ma_virtual_tasks (
    vt_id INT PRIMARY KEY AUTO_INCREMENT,
    assigned_class_id INT DEFAULT NULL,                             -- ID de la clase a la que se le ha asignado la tarea
    assigned_student_id INT DEFAULT NULL,                           -- ID del estudiante en cuyo pool aparece la tarea. Véase la restricción más adelante.
    author_user_id INT NOT NULL,                                    -- ID del usuario que creó la tarea, no tiene por qué ser el estudiante
    title VARCHAR(255) NOT NULL,
    thumbnail MEDIUMBLOB,                                           -- imagen de miniatura
    begin_time TIME NOT NULL,                       
    duration TIME NOT NULL,                                         -- actúa como intervalo
    routine_weekdays SET('L', 'M', 'X', 'J', 'V', 'S', 'D'),        -- días de la semana en los que se pone la tarea

    CONSTRAINT ma_virtual_tasks_fk_assigned_class_id
        FOREIGN KEY (assigned_class_id) REFERENCES ma_classes(class_id),
    CONSTRAINT ma_virtual_tasks_fk_assigned_student_id
        FOREIGN KEY (assigned_student_id) REFERENCES ma_students(user_id),
    CONSTRAINT ma_virtual_tasks_fk_author_user_id
        FOREIGN KEY (author_user_id) REFERENCES ma_users(user_id), -- TODO: SE DEBE COMPROBAR EN CÓDIGO QUE EL USUARIO SEA TUTOR (PROFESIONAL O FAMILIAR)
    CONSTRAINT ma_virtual_tasks_check_assignment
        CHECK ( -- Se comprueba que exactamente una de las claves esté rellenada y la otra sea nula. 
            (assigned_class_id IS NOT NULL AND assigned_student_id IS NULL) 
            OR (assigned_class_id IS NULL AND assigned_student_id IS NOT NULL)
        )
);

CREATE TABLE IF NOT EXISTS ma_vt_steps (
    vt_id INT NOT NULL,
    step_name VARCHAR(128) NOT NULL,
    pictogram_id VARCHAR(255) NOT NULL,
    begin_relative_time TIME, -- Valor admite NULL para cuando los pasos de la tarea no tengan tiempos
    end_relative_time TIME,

    PRIMARY KEY (vt_id, step_name),
    CONSTRAINT ma_vt_steps_fk_vt_id 
        FOREIGN KEY (vt_id) REFERENCES ma_virtual_tasks(vt_id),
    CONSTRAINT ma_vt_steps_check_times 
        CHECK ( 
            (end_relative_time IS NULL AND begin_relative_time IS NULL) 
            OR (end_relative_time >= begin_relative_time)
        )
);

CREATE TABLE IF NOT EXISTS ma_vt_alternative_tasks (
    original_vt_id INT NOT NULL,
    alternative_vt_id INT NOT NULL,

    CONSTRAINT ma_vt_alternative_tasks_fk_original_vt_id
        FOREIGN KEY (original_vt_id) REFERENCES ma_virtual_tasks(vt_id),
    CONSTRAINT ma_vt_alternative_tasks_fk_alternative_vt_id
        FOREIGN KEY (alternative_vt_id) REFERENCES ma_virtual_tasks(vt_id)
);

CREATE TABLE IF NOT EXISTS ma_student_tasks (
    task_id INT PRIMARY KEY AUTO_INCREMENT,
    student_id INT NOT NULL,
    title VARCHAR(255) NOT NULL,
    thumbnail MEDIUMBLOB,                                           -- imagen de miniatura
    begin_date_time DATETIME NOT NULL,                       
    duration TIME NOT NULL,
    completed BOOLEAN NOT NULL DEFAULT FALSE,
    origin_vt_id INT, -- Valor admite NULL

    CONSTRAINT ma_student_tasks_fk_student_id
        FOREIGN KEY (student_id) REFERENCES ma_students(user_id),
    CONSTRAINT ma_student_tasks_fk_origin_vt_id
        FOREIGN KEY (origin_vt_id) REFERENCES ma_virtual_tasks(vt_id)
);

-- migrate:down

