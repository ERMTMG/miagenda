import { getDbPool } from "../db_pool.js";

/**
 * 
 * @param {{
 *  task_id: number,
 *  author_user_id: number,
 *  title: string,
 *  thumbnail: Buffer | null,
 *  begin_timestamp: Date
 *  duration: string
 * }} row 
 * @typedef {{
 *  id: number,
 *  name: string,
 *  authorId: number,
 *  thumbnail: string | null,
 *  beginTime: string,
 *  duration: string,
 * }} TaskRow
 * @returns {TaskRow}
 */
function convertTaskRow(row) {
    return {
        id: row.task_id,
        name: row.title,
        authorId: row.author_user_id,
        thumbnail: row.thumbnail !== null ? row.thumbnail.toString('base64') : null,
        beginTime: row.begin_timestamp.toISOString(),
        duration: row.duration
    };
}

/**
 * 
 * @param {number} studentId 
 * @param {Date} until 
 */
export async function getStudentTasks(studentId, until) {
    const QUERY = `
    WITH tasks AS (
        SELECT
            t.task_id,
            t.author_user_id,
            t.title,
            t.thumbnail,
            ADDTIME(CAST(o.begin_date AS DATETIME), t.begin_time) begin_timestamp,
            t.duration
        FROM 
            ma_tasks t
            LEFT JOIN ma_students s ON s.user_id = t.assigned_student_id
            LEFT JOIN ma_oneshot_tasks o ON o.task_id = t.task_id
        WHERE
            t.assigned_student_id = ?
    ) SELECT * FROM tasks
    WHERE begin_timestamp < ?
    AND ADDTIME(begin_timestamp, duration) > CURRENT_TIMESTAMP();    
    `;
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [studentId, until]);
    return rows.map(convertTaskRow);
}