import { getDbPool } from "../db_pool.js";
import { TaskCreationData, TaskChanges } from "../routes/student/tasks.js";
import { getAttendanceMissCountForStudent } from "./attendance.js";
import { checkTutorManagement } from "./tutor_management.js";
import { getUserRole } from "./user_management.js";

/**
 * @typedef {{
 *  id: number,
 *  title: string,
 *  thumbnail: string | null,
 *  beginDateTime: string,
 *  duration: string,
 *  completed: boolean,
 *  completionEmotion?: string
 * }} TaskRow
 */
export let TaskRow = {}

/**
 * Transforma una fila de salida de la base de datos correspondiente a una tarea a formato JSON estándar.
 * @param {object & { thumbnail: Buffer?, begin_date_time: Date, completion_emotion: string? }} row 
 * @returns {TaskRow}
 */
function convertTaskRow(row) {
    /** @type {TaskRow} */ const output = {
        id: row.task_id,
        title: row.title,
        thumbnail: (row.thumbnail === null ? null : row.thumbnail.toString('base64')),
        beginDateTime: row.begin_date_time.toISOString(),
        duration: row.duration,
        completed: row.completed
    };
    if(row.completion_emotion !== null) {
        output.completionEmotion = row.completion_emotion;
    }
    return output;
}

/**
 * Transforma un _string_ en formato `hh:mm:ss` a un número de minutos.
 * @param {string} hhmmss 
 */
export function hhmmssToMinutes(hhmmss) {
    const [hoursStr, minutesStr, ..._] = hhmmss.split(':');
    return Number(hoursStr) * 60 + Number(minutesStr);
}

/**
 * Obtiene la lista de todas las tareas creadas o incorporadas por un estudiante,
 * desde el principio del día actual hasta la fecha límite dada (pueden terminar después)
 * @param {number} studentId 
 * @param {Date} until La fecha límite.
 */
export async function getStudentTasksList(studentId, until) {
    const QUERY = `
        SELECT
            t.task_id,
            t.title,
            t.thumbnail,
            t.begin_date_time,
            t.duration,
            t.completed,
            t.completion_emotion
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
 * Comprueba si dos intervalos de tiempo se intersecan o no. Los intervalos de tiempo vienen 
 * dados como parejas `(begin, end)` de _timestamps_.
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
 * Obtiene la lista de intervalos de tiempo correspondientes a las tareas de un estudiante.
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
 * Comprueba si el intervalo de tiempo de una tarea solapa con alguna tarea ya existente del alumno.
 * @param {number} studentId 
 * @param {Date} beginDateTime El inicio del intervalo
 * @param {number} durationMinutes La duración del intervalo en minutos
 * @returns {Promise<[boolean, ?number]>} El primer elemento de la pareja es el valor de verdad de si interseca o no. 
 * El segundo elemento contiene `null` si el primero es `false`, y si no, el primer ID de tarea con el que se solapa.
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
 * Función encargada de insertar una nueva tarea con las características dadas en la base de datos.
 * @param {number} studentId 
 * @param {TaskCreationData} taskData
 * @return {Promise<number?>} Devuelve `null` si la tarea no se ha podido crear por razones de solapamiento.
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
 * Devuelve el estudiante autor de una tarea dada.
 * @param {number} taskId 
 * @returns {Promise<number?>} Devuelve `null` si el identificador de tarea no corresponde a ninguna tarea.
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
 * Comprueba si un usuario tiene acceso a una tarea específica; es decir, si el usuario es el alumno autor de la tarea o un tutor suyo.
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
 * Obtiene todos los detalles relevantes de una tarea. 
 * @param {number} taskId 
 * @returns {Promise<{
 *  title: string,
 *  thumbnail: string?,
 *  beginDateTime: string,
 *  duration: string,
 *  completed: boolean,
 *  completionEmotion?: string
 *  originId?: number
 * }?>} El campo `originId` no está presente si la tarea no está creada a partir de una tarea virtual.
 */
export async function getTaskDetails(taskId) {
    const QUERY = `SELECT
        t.title,
        t.thumbnail,
        t.begin_date_time,
        t.duration,
        t.completed,
        t.completion_emotion,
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
        output.originId = taskDetails.origin_vt_id;
    }
    if(taskDetails.completion_emotion !== null) {
        output.completionEmotion = taskDetails.completion_emotion;
    }
    return output;
}

/**
 * Modifica los datos de una tarea.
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
 * Elimina una tarea completamente.
 * @param {number} taskId 
 */
export async function removeTask(taskId) {
    const QUERY = `DELETE FROM ma_student_tasks WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    return (result.affectedRows > 0);
}

/**
 * Marca una tarea como completada.
 * @param {number} taskId 
 * @param {'happy' | 'bored' | 'tired' | 'scared' | 'angry' | 'bad' | undefined} completionEmotion 
 * @returns {Promise<boolean>} Devuelve `true` si la tarea no estaba ya completada.
 */
export async function setTaskAsCompleted(taskId, completionEmotion) {
    const QUERY = `UPDATE ma_student_tasks 
        SET completed = 1, completion_emotion = ?
        WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [
        (completionEmotion === undefined) ? null : completionEmotion,
        taskId
    ]);
    return (result.affectedRows > 0);
}

/**
 * Marca una tarea como incompleta
 * @param {number} taskId 
 * @returns {Promise<boolean>} Devuelve `true` si la tarea no estaba ya completada.
 */
export async function setTaskAsIncomplete(taskId) {
    const QUERY = `UPDATE ma_student_tasks
        SET completed = 0, completion_emotion = NULL
        WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    return (result.affectedRows > 0);
}

/**
 * Devuelve un listado de todas las emociones de completación de tareas que permite la base de datos.
 * @returns {Promise<string[]>}
 */
async function getPossibleTaskEmotions() {
    const QUERY = `SELECT COLUMN_TYPE AS column_type
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE 
        TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'ma_student_tasks'
        AND COLUMN_NAME = 'completion_emotion';`;
    const [rows, _] = await getDbPool().query(QUERY);
    if(rows.length !== 1) {
        throw new Error('La columna `ma_student_tasks.completion_emotion` aparentemente no existe.');
    }
    /** @type {string} */ const columnTypeStr = String(rows[0].column_type ?? rows[0].COLUMN_TYPE ?? '');
    if(columnTypeStr.replace(/^enum\(.*\)$/i, '') !== '') {
        throw new Error('La columna `ma_student_tasks.completion_emotion` aparentemente no es un enumerado.');
    }
    return columnTypeStr                            // formato "enum('a','b',...,'n')"
            .substring(5, columnTypeStr.length - 1) // formato "'a','b',...,'n'"
            .split(',')                             // formato ["'a'","'b'",...,"'n'"]
            .map((value) => value.substring(1, value.length - 1)); // formato ["a","b",..."n"]
}

/**
 * Devuelve un objeto con información sobre las tareas completadas de un alumno entre las dos fechas dadas. Esta inforamción separa las tareas por su emoción al completarlas.
 * @param {number} studentId 
 * @param {string} from En formato `YYYY-MM-DD`
 * @param {string} until En formato `YYYY-MM-DD`
 * @returns {Promise<{
 *  [emotion: string]: number,
 *  noEmotion: number,
 *  total: number
 * }>}
 */
async function getStudentCompletedTaskReport(studentId, from, until) {
    const QUERY = `SELECT 
        t.completion_emotion, 
        COUNT(*) AS completed_task_count
    FROM ma_student_tasks t
    WHERE 
        t.student_id = ?
        AND t.completed = TRUE
        AND DATE(t.begin_date_time) >= ?
        AND DATE(ADDTIME(t.begin_date_time, t.duration)) <= ?
    GROUP BY t.completion_emotion;`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId, from, until]);

    /** Transforma de 
     *  [{completion_emotion: 'a', 'completed_task_count': 1}, {completion_emotion: 'b', completed_task_count: 2}]
     * al formato
     * {a: 1, b: 2}
     @type {{ [k: string]: number }} **/
    const taskReport = Object.fromEntries(
        rows.map(/** @param {{ completion_emotion: string | null, completed_task_count: number }} row */ 
            (row) => [row.completion_emotion ?? 'noEmotion', row.completed_task_count]
        )
    ); 

    const possibleEmotions = await getPossibleTaskEmotions();
    for(const emotion of possibleEmotions) {
        if(!(emotion in taskReport)) {
            taskReport[emotion] = 0;
        }
    }
    if(!('noEmotion' in taskReport)) {
        taskReport.noEmotion = 0;
    }
    const totalTasks = Object.values(taskReport).reduce((a, b) => a + b);
    taskReport.total = totalTasks;
    return taskReport;
}

/**
 * Devuelve el número total de tareas sin completar para un alumno entre las dos fechas dadas.
 * @param {number} studentId 
 * @param {string} from En formato `YYYY-MM-DD`
 * @param {string} until En formato `YYYY-MM-DD`
 */
async function getStudentIncompleteTaskCount(studentId, from, until) {
    const QUERY = `SELECT 
        COUNT(*) AS incomplete_task_count 
    FROM ma_student_tasks t
    WHERE 
        t.student_id = ?
        AND t.completed = FALSE
        AND DATE(t.begin_date_time) >= ?
        AND DATE(ADDTIME(t.begin_date_time, t.duration)) <= ?`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId, from, until]);
    if(rows.length !== 1) {
        throw new Error('No se ha podido obtener el número de tareas incompletas');
    }
    /** @type {number} */ const count = rows[0].incomplete_task_count;
    return count;
}

/**
 * Devuelve un informe completo para un estudiante dado en el intervalo de tiempo indicado por las dos fechas `from` y `until`, 
 * incluyendo tareas completadas, sin completar y el número de faltas.
 * @param {number} studentId 
 * @param {string} from 
 * @param {string} until 
 */
export async function getStudentReport(studentId, from, until) {
    const completedTaskInfo   = await getStudentCompletedTaskReport(studentId, from, until);
    const incompleteTaskCount = await getStudentIncompleteTaskCount(studentId, from, until);
    const missCount           = await getAttendanceMissCountForStudent(studentId, from, until);
    return {
        id: studentId,
        from,
        to: until,
        tasksNotCompleted: incompleteTaskCount,
        tasksCompleted: completedTaskInfo,
        daysMissed: missCount
    };
}