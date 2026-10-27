-- migrate:up
CREATE TABLE ma_students (
    user_id INT PRIMARY KEY,
    autonomy_permission BOOLEAN NOT NULL,

    FOREIGN KEY (user_id) REFERENCES ma_users(user_id)
);

CREATE TABLE ma_dietary_restrictions (
    restriction_name VARCHAR(128) PRIMARY KEY
);

CREATE TABLE ma_student_diets (
    student_id INT NOT NULL,
    student_restriction VARCHAR(128) NOT NULL,

    PRIMARY KEY (student_id, student_restriction),
    FOREIGN KEY (student_id) REFERENCES ma_students(user_id),
    FOREIGN KEY (student_restriction) REFERENCES ma_dietary_restrictions(restriction_name)
);

CREATE TABLE ma_professionals (
    user_id INT PRIMARY KEY,

    FOREIGN KEY (user_id) REFERENCES ma_users(user_id)
);

CREATE TABLE ma_family_tutors (
    user_id INT PRIMARY KEY,
    
    FOREIGN KEY (user_id) REFERENCES ma_users(user_id)
);

CREATE TABLE ma_admins (
    user_id INT PRIMARY KEY,
    
    FOREIGN KEY (user_id) REFERENCES ma_users(user_id)
);

CREATE TABLE ma_professional_management (
    prof_id INT NOT NULL,
    managed_student_id INT NOT NULL,

    PRIMARY KEY (prof_id, managed_student_id),
    FOREIGN KEY (prof_id) REFERENCES ma_professionals(user_id),
    FOREIGN KEY (managed_student_id) REFERENCES ma_students(user_id)
);

CREATE TABLE ma_tutor_management (
    tutor_id INT NOT NULL,
    managed_student_id INT NOT NULL,

    PRIMARY KEY (tutor_id, managed_student_id),
    FOREIGN KEY (tutor_id) REFERENCES ma_family_tutors(user_id),
    FOREIGN KEY (managed_student_id) REFERENCES ma_students(user_id)
);

CREATE TABLE ma_tasks (
    task_id INT PRIMARY KEY AUTO_INCREMENT,
    assigned_student_id INT NOT NULL,                               -- ID del estudiante en cuyo horario aparece la tarea
    author_user_id INT NOT NULL,                                    -- ID del usuario que creó la tarea, no tiene por qué ser el estudiante
    title VARCHAR(255) NOT NULL,
    thumbnail MEDIUMBLOB,                                           -- imagen de miniatura
    description_mode ENUM('txt', 'pictogram', 'audio') NOT NULL,    -- tipo de descripción
    task_description MEDIUMBLOB,                                    -- archivo de descripción, puded ser texto plano, audio o una secuencia de IDs de pictogramas.
    begin_time TIME NOT NULL,                       
    duration TIME NOT NULL,                                         -- actúa como intervalo

    FOREIGN KEY (assigned_student_id) REFERENCES ma_students(user_id),
    FOREIGN KEY (author_user_id) REFERENCES ma_users(user_id)
);

CREATE TABLE ma_recurrent_tasks (
    task_id INT PRIMARY KEY,
    recurrence_weekdays SET('L', 'M', 'X', 'J', 'V', 'S', 'D') NOT NULL,

    FOREIGN KEY (task_id) REFERENCES ma_tasks(task_id)
);

CREATE TABLE ma_oneshot_tasks (
    task_id INT PRIMARY KEY,
    begin_date DATE NOT NULL,

    FOREIGN KEY (task_id) REFERENCES ma_tasks(task_id)
);

CREATE TABLE ma_alternate_tasks (
    primary_task_id INT PRIMARY KEY,
    alternate_task_id INT UNIQUE NOT NULL,

    FOREIGN KEY (primary_task_id) REFERENCES ma_oneshot_tasks(task_id),
    FOREIGN KEY (alternate_task_id) REFERENCES ma_oneshot_tasks(task_id)
);

-- migrate:down

DROP TABLE ma_alternate_tasks;
DROP TABLE ma_oneshot_tasks;
DROP TABLE ma_recurrent_tasks;
DROP TABLE ma_tasks;
DROP TABLE ma_tutor_management;
DROP TABLE ma_professional_management;
DROP TABLE ma_admins;
DROP TABLE ma_family_tutors;
DROP TABLE ma_professionals;
DROP TABLE ma_student_diets;
DROP TABLE ma_dietary_restrictions;
DROP TABLE ma_students;
