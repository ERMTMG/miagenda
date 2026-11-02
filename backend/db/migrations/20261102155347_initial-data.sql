-- migrate:up
-- las contraseñas son todas "password"
INSERT INTO ma_users(user_name, pass_hash, pass_salt, usable) 
    VALUES ('Pepito González', '5b02f8c3bee36dd41f3912a23112eb7cf1ba369f6a42dd2458b5866d1bbc914d', '5ExcyJMW3bwRgda6', 1);
INSERT INTO ma_users(user_name, pass_hash, pass_salt, usable) 
    VALUES ('Manuel Gutiérrez', '746cb07a67f076fcaabefa5cf07975c8c300e5423f693aa04ed1a0829e7b70de', 'pRCHnNfBfppwDJcI', 1);
INSERT INTO ma_users(user_name, pass_hash, pass_salt, usable) 
    VALUES ('Teresa Delgado', '83416510899140945db4cb4c5bff51ec4608bff607f8d1aaad24c1fb10c761f5', 'W0v5Spj6RMn20T94', 1);
INSERT INTO ma_users(user_name, pass_hash, pass_salt, usable) 
    VALUES ('María Martínez', 'bb3a7b602082e4e686936bb45c7a294b09590d589a5994e051bf2a9af5fa7963', 'fTRSoVbUINmwBmtR', 1);

INSERT INTO ma_admins (user_id) 
    VALUES ((SELECT user_id FROM ma_users WHERE user_name = 'Pepito González'));
INSERT INTO ma_professionals (user_id) 
    VALUES ((SELECT user_id FROM ma_users WHERE user_name = 'Manuel Gutiérrez'));
INSERT INTO ma_family_tutors (user_id) 
    VALUES ((SELECT user_id FROM ma_users WHERE user_name = 'Teresa Delgado'));
INSERT INTO ma_students (user_id, autonomy_permission) 
    VALUES ((SELECT user_id FROM ma_users WHERE user_name = 'María Martínez'), 1);

INSERT INTO ma_tasks (assigned_student_id, author_user_id, title, description_mode, begin_time, duration)
    VALUES(
        (SELECT user_id FROM ma_users WHERE user_name = 'María Martínez'),
        (SELECT user_id FROM ma_users WHERE user_name = 'María Martínez'),
        'Probar la aplicación',
        'txt',
        TIME'17:00:00',
        TIME'01:00:00'
    );

-- migrate:down

DELETE FROM ma_tasks WHERE author_user_id = (SELECT user_id FROM ma_users WHERE user_name = 'María Martínez');

DELETE FROM ma_students WHERE user_id = (SELECT user_id FROM ma_users WHERE user_name = 'María Martínez');
DELETE FROM ma_family_tutors WHERE user_id = (SELECT user_id FROM ma_users WHERE user_name = 'Teresa Delgado');
DELETE FROM ma_professionals WHERE user_id = (SELECT user_id FROM ma_users WHERE user_name = 'Manuel Gutiérrez');
DELETE FROM ma_admins WHERE user_id = (SELECT user_id FROM ma_users WHERE user_name = 'Pepito González');

DELETE FROM ma_users WHERE user_id >= (SELECT user_id FROM ma_users WHERE user_name = 'Pepito González') AND user_id <= (SELECT user_id FROM ma_users WHERE user_name = 'María Martínez');
