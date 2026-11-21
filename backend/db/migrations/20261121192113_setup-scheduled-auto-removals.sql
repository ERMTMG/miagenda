-- migrate:up

CREATE EVENT ma_cleanup_expired_sessions 
ON SCHEDULE EVERY 5 MINUTE 
DO
    DELETE FROM ma_sessions WHERE expiration_time < CURRENT_TIMESTAMP();

CREATE EVENT ma_cleanup_completed_tasks
ON SCHEDULE EVERY 5 MINUTE
DO BEGIN
    CREATE TEMPORARY TABLE ma_tmp_tasks_to_delete
        AS SELECT task_id 
        FROM ma_oneshot_tasks o
        WHERE o.completed = TRUE AND o.begin_date < NOW() - INTERVAL 7 DAY;
    
    DELETE FROM ma_oneshot_tasks WHERE task_id IN (
        SELECT task_id FROM ma_tmp_tasks_to_delete
    );

    DELETE FROM ma_tasks WHERE task_id IN (
        SELECT task_id FROM ma_tmp_tasks_to_delete
    );
END;


-- migrate:down

DROP EVENT ma_cleanup_completed_tasks;
DROP EVENT ma_cleanup_expired_sessions;
