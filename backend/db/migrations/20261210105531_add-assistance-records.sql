-- migrate:up
CREATE TABLE ma_assistance_misses (
    student_id INT NOT NULL,
    class_id INT NOT NULL,
    miss_date DATE NOT NULL,

    PRIMARY KEY (student_id, class_id, miss_date),
    CONSTRAINT ma_assistance_misses_fk_student_id
        FOREIGN KEY (student_id) REFERENCES ma_students (user_id),
    CONSTRAINT ma_assistance_misses_fk_student_id_class_id
        FOREIGN KEY (student_id, class_id) REFERENCES ma_class_members (member_id, class_id)
);

-- migrate:down
DROP TABLE ma_assistance_misses;
