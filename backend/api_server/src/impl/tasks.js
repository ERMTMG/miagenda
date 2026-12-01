import { getDbPool } from "../db_pool.js";
import { TaskCreationData, TaskChanges } from "../routes/student/tasks.js";
import { checkTutorManagement } from "./tutor_management.js";
import { getUserRole } from "./user_management.js";

/**
 * @typedef {{
 *  id: number,
 *  title: string,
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
        title: row.title,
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
export function hhmmssToMinutes(hhmmss) {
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
            AND ADDTIME(t.begin_date_time, duration) > ?
        ORDER BY t.begin_date_time;    
    `;
    const lowerLimit = new Date();
    lowerLimit.setHours(0, 0, 0);
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [studentId, until, lowerLimit]);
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
export async function doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes) {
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

/**
 * 
 * @param {number} taskId 
 * @returns {Promise<number?>}
 */
async function getTaskStudent(taskId) {
    const QUERY = `SELECT t.student_id FROM ma_student_tasks t WHERE t.task_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    if(rows.length !== 1) {
        return null;
    }
    return rows[0].student_id;
}

/**
 * 
 * @param {number} userId 
 * @param {number} taskId 
 */
export async function canUserSeeTask(userId, taskId) {
    const userRole = await getUserRole(userId);
    const taskStudentId = await getTaskStudent(taskId);
    if(taskStudentId === null || userRole === null || userRole === 'administrator') {
        return false;
    } else if(userRole === 'student') {
        return (taskStudentId === userId);
    } else {
        const [userManagesStudent, _] = await checkTutorManagement(userId, taskStudentId);
        return (userManagesStudent === true);
    }
}

/**
 * 
 * @param {number} taskId 
 * @returns {Promise<{
 *  title: string,
 *  thumbnail: string?,
 *  beginDateTime: string,
 *  duration: string,
 *  completed: boolean,
 *  originId?: number
 * }?>}
 */
export async function getTaskDetails(taskId) {
    const QUERY = `SELECT
        t.title,
        t.thumbnail,
        t.begin_date_time,
        t.duration,
        t.completed,
        t.origin_vt_id
    FROM ma_student_tasks t
    WHERE t.task_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    if(rows.length !== 1) {
        return null;
    }
    /** 
     * @type {{ title: string, thumbnail: Buffer?, begin_date_time: Date, 
     *  duration: string, completed: boolean, origin_vt_id: number? }} 
    */
    const taskDetails = rows[0];
    const output = {
        title: taskDetails.title,
        thumbnail: (taskDetails.thumbnail === null ? null : taskDetails.thumbnail.toString('base64')),
        beginDateTime: taskDetails.begin_date_time.toISOString(),
        duration: taskDetails.duration,
        completed: taskDetails.completed,
    }
    if(taskDetails.origin_vt_id !== null) {
        output.originId = taskDetails.origin_vt_id
    }
    return output;
}

/**
 * 
 * @param {number} taskId 
 * @param {TaskChanges} changes 
 */
export async function setTaskData(taskId, changes) {
    const updateData = {
        title: changes.title,
        thumbnail: changes.thumbnail,
    };
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_student_tasks SET ${queryUpdatePart} WHERE task_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, taskId]);
        return (result.affectedRows > 0);
    }
    return false;
}

/**
 * 
 * @param {number} taskId 
 */
export async function removeTask(taskId) {
    const QUERY = `DELETE FROM ma_student_tasks WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    return (result.affectedRows > 0);
}

/**
 * 
 * @param {number} taskId 
 */
export async function toggleTaskCompletion(taskId) {
    // Truquito, usar `LAST_INSERT_ID` guarda el nuevo valor en el campo `insertId` del resultado sin tener que hacer otro SELECT
    const QUERY = `UPDATE ma_student_tasks 
        SET completed = LAST_INSERT_ID(NOT completed) 
        WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    if(result.affectedRows === 0) {
        return null;
    } else {
        return Boolean(result.insertId);
    }
}