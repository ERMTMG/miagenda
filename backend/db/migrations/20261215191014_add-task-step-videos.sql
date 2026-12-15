-- migrate:up
ALTER TABLE ma_vt_steps
    ADD COLUMN video_link VARCHAR(128) DEFAULT NULL;

-- migrate:down
ALTER TABLE ma_vt_steps
    DROP COLUMN video_link;
