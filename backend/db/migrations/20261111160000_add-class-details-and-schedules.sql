-- migrate:up

ALTER TABLE ma_classes
    ADD COLUMN classroom VARCHAR(128) NOT NULL DEFAULT '' AFTER pictogram_id,
    ADD COLUMN teacher VARCHAR(128) NOT NULL DEFAULT '' AFTER classroom,
    ADD COLUMN image_blob MEDIUMBLOB NULL AFTER teacher;

CREATE TABLE ma_class_schedules (
    schedule_id INT NOT NULL AUTO_INCREMENT,
    class_name VARCHAR(64) NOT NULL,
    day VARCHAR(16) NOT NULL,
    start_time TIME NULL,
    end_time TIME NULL,
    schedule_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (schedule_id),
    KEY idx_ma_class_schedules_class (class_name),
    CONSTRAINT fk_ma_class_schedules_class
        FOREIGN KEY (class_name) REFERENCES ma_classes (class_name)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- migrate:down

DROP TABLE ma_class_schedules;

ALTER TABLE ma_classes
    DROP COLUMN image_blob,
    DROP COLUMN teacher,
    DROP COLUMN classroom;
