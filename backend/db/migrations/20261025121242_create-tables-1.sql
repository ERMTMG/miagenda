-- migrate:up

CREATE TABLE ma_users (
    user_id INT PRIMARY KEY AUTO_INCREMENT, -- id usuario (no el nombre)
    user_name VARCHAR(64) NOT NULL,        -- nombre usado
    pass_hash VARCHAR(256) NOT NULL,       -- hash de la contraseña
    pass_salt VARCHAR(16) NOT NULL,        -- sal añadida al hash (véase "https://en.wikipedia.org/wiki/Salt_(cryptography)")
    user_img MEDIUMBLOB,                    -- imagen usada 
    usable BOOLEAN NOT NULL                 -- usuario dado de alta o no?
);

CREATE TABLE ma_sessions (
    session_id VARCHAR(64) PRIMARY KEY,   
    user_id INT NOT NULL,                   -- usuario asociado a la sesión
    creation_time TIMESTAMP NOT NULL,
    last_activity_time TIMESTAMP NOT NULL,
    expiration_time TIMESTAMP NOT NULL,

    FOREIGN KEY (user_id) REFERENCES ma_users(user_id)
);

-- Este trigger le da un valor por defecto al tiempo de expiración de las sesiones. 
CREATE TRIGGER trg_ma_session_expiration_time BEFORE INSERT ON ma_sessions 
FOR EACH ROW BEGIN
    IF NEW.expiration_time IS NULL THEN
        SET NEW.expiration_time = DATE_ADD(NEW.creation_time, INTERVAL 1 WEEK);
    END IF;
END;

CREATE TABLE ma_classes (
    class_name VARCHAR(64) PRIMARY KEY,
    pictogram_id VARCHAR(255) NOT NULL -- No sé cómo exactamente se van a identificar los pictogramas, por lo pronto he puesto un varchar
);

CREATE TABLE ma_class_members (
    member_id INT NOT NULL,
    class_name VARCHAR(64) NOT NULL,
    
    PRIMARY KEY (member_id, class_name),
    FOREIGN KEY (member_id) REFERENCES ma_users (user_id),
    FOREIGN KEY (class_name) REFERENCES ma_classes (class_name)
);

-- migrate:down

DROP TABLE ma_class_members;
DROP TABLE ma_classes;
DROP TRIGGER trg_ma_session_expiration_time;
DROP TABLE ma_sessions;
DROP TABLE ma_users;