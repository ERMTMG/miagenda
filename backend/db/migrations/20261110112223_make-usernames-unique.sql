-- migrate:up
ALTER TABLE ma_users ADD CONSTRAINT ma_users_unique_user_name UNIQUE (user_name);

-- migrate:down
ALTER TABLE ma_users DROP CONSTRAINT ma_users_unique_user_name;
