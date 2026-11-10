import { getDbPool } from "../db_pool.js";
import { TaskCreationData } from "../routes/student/tasks.js";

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

/**
 * 
 * @param {Date} dateTime 
 * @returns {[string, string]} El primer elemento es la cadena de fecha `YYYY-MM-DD` y el segundo es la cadena de hora `HH:MM:SS`
 */
function separateDateTime(dateTime) {
    const dateString = `${dateTime.getFullYear()}-${dateTime.getMonth()}-${dateTime.getDate()}`;
    const timeString = `${dateTime.getHours()}:${dateTime.getMinutes()}:${dateTime.getSeconds()}`;
    return [dateString, timeString];
}

/**
 * 
 * @param {number} studentId 
 * @param {number} authorId 
 * @param {{
 *  title: string,
 *  thumbnail: Buffer | null,
 *  descriptionMode: 'txt' | 'pictogram' | 'audio',
 *  description: Buffer | null,
 *  beginTime: string,
 *  duration: string
 * }} genericTaskCreationData 
 * @returns {Promise<number>} 
 */
async function createNewGenericTask(studentId, authorId, genericTaskCreationData) {
    const QUERY = `
    INSERT INTO ma_tasks 
        (assigned_student_id, author_user_id, title, thumbnail, description_mode, task_description, begin_time, duration)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?);`;
    const [result, _] = await getDbPool().execute(QUERY, [
        studentId, 
        authorId, 
        genericTaskCreationData.title, 
        genericTaskCreationData.thumbnail, 
        genericTaskCreationData.descriptionMode,
        genericTaskCreationData.description,
        genericTaskCreationData.beginTime,
        genericTaskCreationData.duration
    ]);
    return result.insertId;
}

/**
 * 
 * @param {number} taskId 
 * @param {string} beginDate 
 */
async function makeTaskOneshot(taskId, beginDate) {
    const QUERY = `INSERT INTO ma_oneshot_tasks (task_id, begin_date) VALUES (?, ?);`;
    await getDbPool().execute(QUERY, [taskId, beginDate]);
}

/**
 * 
 * @param {number} studentId 
 * @param {number} authorId 
 * @param {TaskCreationData} taskCreationData 
 * @param {'offschool' | 'onschool'} timeRestriction 
 */
export async function createNewStudentTask(studentId, authorId, taskCreationData, timeRestriction) {
    const {beginTime: beginDateTime, ...filteredCreationData} = taskCreationData;
    const [beginDate, beginTime] = separateDateTime(beginDateTime);
    // TODO: Comprobar aquí la restricción de si está fuera o dentro del horario escolar (hay que comprobar festivos y etc.)
    const genericTaskCreationData = { ...filteredCreationData, beginTime };

    const taskId = await createNewGenericTask(studentId, authorId, genericTaskCreationData);
    await makeTaskOneshot(taskId, beginDate);
    return taskId;
}