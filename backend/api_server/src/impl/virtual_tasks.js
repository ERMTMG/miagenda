import { getDbPool } from "../db_pool.js";
import { VirtualTaskCreationData } from "../routes/tutor/virtual_tasks.js";

/**
 * @typedef {{
 *  id: number,
 *  title: string,
 *  thumbnail: string?,
 *  beginTime: string,
 *  duration: string,
 *  weekdays: string
 * }} VirtualTaskRow
 */


/**
 * 
 * @param {{[k: string]: string} & { thumbnail: Buffer?, vt_id: number }} row 
 * @returns {VirtualTaskRow}
 */
function convertVirtualTaskRow(row) {
    return {
        id: row.vt_id,
        title: row.title,
        thumbnail: (row.thumbnail === null) ? null : row.thumbnail.toString('base64'),
        beginTime: row.begin_time,
        duration: row.duration,
        weekdays: row.routine_weekdays
    };
}

/**
 * 
 * @param {'class' | 'student'} forType 
 * @param {number} id 
 * @param {number} tutorId 
 * @returns {Promise<VirtualTaskRow[]>}
 */
export async function getVirtualTasksList(tutorId, forType, id) {
    const QUERY = `SELECT
        v.vt_id,
        v.title,
        v.thumbnail,
        v.begin_time,
        v.duration,
        v.routine_weekdays
    FROM ma_virtual_tasks v
    WHERE ${(forType === 'class' ? 'v.assigned_class_id' : 'v.assigned_student_id')} = ?
        AND v.author_user_id = ?;`;
    
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [id, tutorId]);
    return rows.map(convertVirtualTaskRow);
}

/**
 * 
 * @param {number} tutorId 
 * @param {'class' | 'student'} forType 
 * @param {number} id 
 * @param {VirtualTaskCreationData} virtualTaskCreationData 
 * @returns {Promise<number>}
 */
export async function createNewVirtualTask(tutorId, forType, id, virtualTaskCreationData) {
    const assignedField = (forType === 'class') ? 'assigned_class_id' : 'assigned_student_id';
    const QUERY = `INSERT INTO ma_virtual_tasks 
        (${assignedField}, author_user_id, title, thumbnail, begin_time, duration, routine_weekdays)
    VALUES 
        (?, ?, ?, ?, ?, ?, ?);`;
    const { title, thumbnail, beginTime, duration, weekdays } = virtualTaskCreationData;
    const [result, _] = await getDbPool().execute(
        QUERY, 
        [id, tutorId, title, thumbnail, beginTime, duration, weekdays]
    );
    return result.insertId;
}

/**
 * 
 * @param {number} studentId 
 * @param {'L' | 'M' | 'X' | 'J' | 'V' | 'S' | 'D'} day 
 */
export async function getVirtualTasksForStudent(studentId, day) {
    const QUERY = `SELECT
        v.vt_id,
        v.title,
        v.thumbnail,
        v.begin_time,
        v.duration,
        v.routine_weekdays
    FROM ma_virtual_tasks v
    WHERE 
        (
            v.assigned_student_id = ?
            OR EXISTS(SELECT 1 FROM ma_class_members c WHERE c.member_id = ? AND c.class_id = v.assigned_class_id)
        ) 
        AND FIND_IN_SET(?, v.routine_weekdays);`;
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [studentId, studentId, day]);
    return rows.map(convertVirtualTaskRow);
}