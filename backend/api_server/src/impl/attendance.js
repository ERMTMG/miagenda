import { getDbPool } from "../db_pool.js";
import { dateToYyyymmdd } from "../routes/tutor/tasks.js";
import { getClassName } from "./class_management.js";

/**
 * Añade faltas en una clase y un día para la lista de alumnos con los identificadores dados.
 * @param {number} classId 
 * @param {string} date La fecha de falta en formato `YYYY-MM-DD`
 * @param {number[]} studentIds 
 * @returns {Promise<boolean>} Devuelve `true` solo si todos los identificadores de alumno eran válidos (es decir, existían y no tenían ya una falta con esas condiciones)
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
 * Devuelve una lista de todas las faltas del alumno dado en el intervalo de tiempo designado entre `from` y `until`, ambos inclusive.
 * @param {number} studentId 
 * @param {string} from En formato `YYYY-MM-DD`
 * @param {string} until En formato `YYYY-MM-DD`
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
 * Obtiene solamente el número de faltas del alumno dado entre las fechas `from` y `until`.
 * @param {number} studentId 
 * @param {string} from En formato `YYYY-MM-DD`
 * @param {string} until En formato `YYYY-MM-DD`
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
 * Elimina una falta específica, únicamente identificada por su alumno, clase y día.
 * @param {number} studentId 
 * @param {number} classId 
 * @param {string} missDate 
 * @returns {Promise<boolean>} Devuelve `true` solo si la falta en cuestión existía.
 */
export async function deleteAttendanceMiss(studentId, classId, missDate) {
    const QUERY = `DELETE FROM ma_assistance_misses WHERE student_id = ? AND class_id = ? AND miss_date = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [studentId, classId, missDate]);
    return (result.affectedRows > 0);
}