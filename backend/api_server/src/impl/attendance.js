import { getDbPool } from "../db_pool.js";
import { dateToYyyymmdd } from "../routes/tutor/tasks.js";
import { getClassName } from "./class_management.js";

/**
 * 
 * @param {number} classId 
 * @param {string} date 
 * @param {number[]} studentIds 
 */
export async function addAttendanceMissesForClass(classId, date, studentIds) {
    const QUERY = `INSERT INTO ma_assistance_misses (student_id, class_id, miss_date) VALUES ?`;
    const values = studentIds.map(
        /** @returns {[number, number, string]} */ (studentId) => [studentId, classId, date]
    );

    console.log(values);

    const [result, _] = await getDbPool().query(QUERY, [values]);
    return (result.affectedRows == studentIds.length);
}

/**
 * 
 * @param {number} studentId 
 * @param {string} from 
 * @param {string} until 
 */
export async function getAttendanceMissesForStudent(studentId, from, until) {
    const QUERY = `SELECT 
        m.class_id,
        m.miss_date
    FROM ma_assistance_misses m
    WHERE
        m.student_id = ?
        AND m.miss_date >= ?
        AND m.miss_date <= ?;`;
    /** @type {[object[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, [studentId, from, until]);
    return await Promise.all(rows.map(async (row) => {
        /** @type { Date } */ const date = row.miss_date;
        return {
            classId: row.class_id,
            className: await getClassName(row.class_id),
            date: dateToYyyymmdd(date)
        };
    }));
}

/**
 * 
 * @param {number} studentId 
 * @param {string} from 
 * @param {string} until 
 * @returns {Promise<number>}
 */
export async function getAttendanceMissCountForStudent(studentId, from, until) {
    const QUERY = `SELECT COUNT(*) AS miss_count FROM ma_assistance_misses m WHERE
        m.student_id = ?
        AND m.miss_date >= ?
        AND m.miss_date <= ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId, from, until]);
    if(rows.length !== 1) {
        return -1;
    }
    return rows[0].miss_count;
}

/**
 * 
 * @param {number} studentId 
 * @param {number} classId 
 * @param {string} missDate 
 */
export async function deleteAttendanceMiss(studentId, classId, missDate) {
    const QUERY = `DELETE FROM ma_assistance_misses WHERE student_id = ? AND class_id = ? AND miss_date = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [studentId, classId, missDate]);
    return (result.affectedRows > 0);
}