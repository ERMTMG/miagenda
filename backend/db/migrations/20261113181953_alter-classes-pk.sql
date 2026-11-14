-- migrate:up
SELECT CONSTRAINT_NAME INTO @fk_name -- Esto se encarga de quitar la restricción de clave externa de ma_class_members
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'ma_class_members'
  AND COLUMN_NAME = 'class_name'
  AND REFERENCED_TABLE_NAME = 'ma_classes'
  AND REFERENCED_COLUMN_NAME = 'class_name';

SET @sql = CONCAT(
    'ALTER TABLE ma_class_members DROP FOREIGN KEY `',
    REPLACE(@fk_name, '`', '``'),
    '`'
);

PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

ALTER TABLE ma_classes 
    DROP PRIMARY KEY, 
    ADD COLUMN class_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY;

ALTER TABLE ma_class_members ADD COLUMN class_id INT NULL;

UPDATE ma_class_members AS m JOIN ma_classes AS c ON m.class_name = c.class_name -- Cambiar las IDs de la clave externa al nuevo ID numérico
    SET m.class_id = c.class_id;

ALTER TABLE ma_class_members
    DROP PRIMARY KEY,
    DROP COLUMN class_name,
    MODIFY COLUMN class_id INT NOT NULL,
    ADD PRIMARY KEY (member_id, class_id),
    ADD CONSTRAINT fk_class_members_class FOREIGN KEY (class_id) REFERENCES ma_classes (class_id);

-- migrate:down
ALTER TABLE ma_class_members
    ADD COLUMN class_name VARCHAR(64) NULL;

UPDATE ma_class_members AS m
JOIN ma_classes AS c
    ON m.class_id = c.class_id
SET m.class_name = c.class_name;

ALTER TABLE ma_classes
    ADD UNIQUE KEY uq_class_name (class_name);

ALTER TABLE ma_class_members
    DROP FOREIGN KEY fk_class_members_class,
    DROP PRIMARY KEY,
    DROP COLUMN class_id,
    MODIFY COLUMN class_name VARCHAR(64) NOT NULL,
    ADD PRIMARY KEY (member_id, class_name),
    ADD CONSTRAINT fk_member_class
        FOREIGN KEY (class_name)
        REFERENCES ma_classes (class_name);

ALTER TABLE ma_classes
    DROP PRIMARY KEY,
    DROP INDEX uq_class_name,
    DROP COLUMN class_id,
    ADD PRIMARY KEY (class_name);