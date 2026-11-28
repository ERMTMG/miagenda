import { getDbPool } from "../db_pool.js";
import { TaskCreationData } from "../routes/student/tasks.js";

/**
 * @typedef {{
 *  id: number,
 *  name: string,
 *  thumbnail: string | null,
 *  beginDateTime: string,
 *  duration: string,
 *  completed: boolean
 * }} TaskRow
 */
export let TaskRow = {}

/**
 * 
 * @param {object & { thumbnail: Buffer?, begin_date_time: Date }} row 
 * @returns {TaskRow}
 */
function convertTaskRow(row) {
    return {
        id: row.task_id,
        name: row.title,
        thumbnail: (row.thumbnail === null ? null : row.thumbnail.toString('base64')),
        beginDateTime: row.begin_date_time.toISOString(),
        duration: row.duration,
        completed: row.completed
    };
}

/**
 * 
 * @param {string} hhmmss 
 */
function hhmmssToMinutes(hhmmss) {
    const [hoursStr, minutesStr, ..._] = hhmmss.split(':');
    return Number(hoursStr) * 60 + Number(minutesStr);
}

/**
 * 
 * @param {number} studentId 
 * @param {Date} until 
 */
export async function getStudentTasksList(studentId, until) {
    const QUERY = `
    WITH tasks AS (
        SELECT
            t.task_id,
            t.title,
            t.thumbnail,
            t.begin_date_time,
            t.duration,
            t.completed
        FROM 
            ma_student_tasks t
        WHERE
            t.student_id = ?
            AND t.begin_date_time < ?
            AND ADDTIME(t.begin_date_time, duration) > CURRENT_TIMESTAMP()
        ORDER BY t.begin_date_time;    
    `;
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [studentId, until]);
    return rows.map(convertTaskRow);
}

/**
 * Comprueba si dos intervalos de tiempo se intersecan o no.
 * @param {number} beginTs1 
 * @param {number} endTs1 
 * @param {number} beginTs2 
 * @param {number} endTs2 
 * @returns {boolean}
 */
function doIntervalsIntersect(beginTs1, endTs1, beginTs2, endTs2) {
    if(beginTs1 < beginTs2) {
        return (endTs1 > beginTs2)
    } else {
        return (endTs2 > beginTs1)
    }
}

/**
 * 
 * @param {number} studentId 
 * @returns {Promise<Array<{
 *  id: number,
 *  beginTime: number,
 *  endTime: number
 * }>>}
 */
async function getTaskIntervals(studentId) {
    const QUERY = `SELECT
        t.task_id,
        t.begin_date_time,
        t.duration
    FROM ma_student_tasks t
    WHERE t.student_id = ?;`;
    /** @type {[Array<{ task_id: number, begin_date_time: Date, duration: string }>, _]} */
    const [rows, _] = await getDbPool().query(QUERY, [studentId]);
    return rows.map((row) => {
        const { task_id: id, begin_date_time: beginDateTime, duration } = row;
        const durationMinutes = hhmmssToMinutes(duration);
        const endDateTime = new Date(beginDateTime);
        endDateTime.setMinutes(endDateTime.getMinutes() + durationMinutes);
        return {
            id,
            beginTime: beginDateTime.getTime(),
            endTime: endDateTime.getTime()
        };
    });
}

/**
 * 
 * @param {number} studentId 
 * @param {Date} beginDateTime 
 * @param {number} durationMinutes 
 * @returns {Promise<[boolean, ?number]>}
 */
async function doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes) {
    const endDateTime = new Date(beginDateTime);
    endDateTime.setMinutes(beginDateTime.getMinutes() + durationMinutes);
    const thisTaskBeginTs = beginDateTime.getTime();
    const thisTaskEndTs = endDateTime.getTime();

    const otherTasks = await getTaskIntervals(studentId);
    for(const otherTask of otherTasks) {
        const { 
            id: otherTaskId,
            beginTime: otherTaskBeginTs, 
            endTime: otherTaskEndTs 
        } = otherTask;
        if(doIntervalsIntersect(thisTaskBeginTs, thisTaskEndTs, otherTaskBeginTs, otherTaskEndTs)) {
            return [true, otherTaskId];
        }
    }
    return [false, null];
}

/**
 * 
 * @param {number} studentId 
 * @param {TaskCreationData} taskData
 * @return {Promise<number?>} 
 */
export async function createNewStudentTask(studentId, taskData) {
    const { beginTime: beginDateTime, duration } = taskData;
    const durationMinutes = hhmmssToMinutes(duration);
    const [intersectionCheck, _0] = await doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes);
    if(intersectionCheck) {
        return null;
    }

    const QUERY = `
    INSERT INTO ma_student_tasks 
        (student_id, title, thumbnail, begin_date_time, duration)
    VALUES
        (?, ?, ?, ?, ?);`;
    const [result, _1] = await getDbPool().execute(QUERY, 
        [studentId, taskData.title, taskData.thumbnail, taskData.beginTime, taskData.duration]
    );
    return result.insertId; 
}