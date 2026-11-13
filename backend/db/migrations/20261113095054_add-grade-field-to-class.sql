-- migrate:up
ALTER TABLE ma_classes ADD COLUMN class_grade VARCHAR(32);

-- migrate:down
ALTER TABLE ma_classes DROP COLUMN class_grade;