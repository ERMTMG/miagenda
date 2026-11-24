import { getDbPool } from "../db_pool.js";
import { TaskCreationData } from "../routes/student/tasks.js";
import Holidays from 'date-holidays';
import { TaskChanges } from "../routes/user/tasks_general.js";

/**
 * Transforma una fila de salida de la base de datos correspondiente a una tarea a formato JSON estándar.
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
 * Obtiene todas las tareas correspondientes a un estudiante anteriores a la fecha indicada.
 * @param {number} studentId 
 * @param {Date} until 
 */
export async function getStudentTasks(studentId, until) {
    const [debugRows] = await getDbPool().query(`
        SELECT 
            t.task_id,
            t.assigned_student_id,
            t.title,
            o.begin_date,
            t.begin_time,
            t.duration,
            ADDTIME(CAST(o.begin_date AS DATETIME), t.begin_time) AS begin_timestamp,
            ADDTIME(ADDTIME(CAST(o.begin_date AS DATETIME), t.begin_time), t.duration) AS end_timestamp,
            CURRENT_TIMESTAMP() AS db_now
        FROM ma_tasks t
        LEFT JOIN ma_oneshot_tasks o ON o.task_id = t.task_id
        WHERE t.assigned_student_id = ?;
    `, [studentId]);

    console.log('[DEBUG getStudentTasks]', { studentId, until, debugRows });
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
export function separateDateTime(dateTime) {
    const yyyy      = dateTime.getFullYear().toString().padStart(4, '0');
    const mmonths   = (dateTime.getMonth()+1).toString().padStart(2, '0');
    const dd        = dateTime.getDate().toString().padStart(2, '0');
    const hh        = dateTime.getHours().toString().padStart(2, '0');
    const mminutes  = dateTime.getMinutes().toString().padStart(2, '0');
    const ss        = dateTime.getSeconds().toString().padStart(2, '0');

    const dateString = `${yyyy}-${mmonths}-${dd}`;
    const timeString = `${hh}:${mminutes}:${ss}`;
    return [dateString, timeString];
}

/**
 * Introduce en la base de datos la información de una tarea genérica sin especificar el tipo.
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
 * Clasifica una tarea creada como tarea individual, indicando su fecha de inicio.
 * @param {number} taskId 
 * @param {string} beginDate 
 */
async function makeTaskOneshot(taskId, beginDate) {
    const QUERY = `INSERT INTO ma_oneshot_tasks (task_id, begin_date) VALUES (?, ?);`;
    await getDbPool().execute(QUERY, [taskId, beginDate]);
}

const holidays = new Holidays('ES', 'AN');
const SCHOOL_TIME_BEGIN = 8; // TODO: cambiar esto a los valores reales
const SCHOOL_TIME_END = 15;

/**
 * Comprueba si una fecha corresponde a un día laboral.
 * @param {Date} date 
 */
function isWorkDay(date) {
    const weekday = date.getDay();
    if(weekday === 6 || weekday === 0) { // 6 es sábado, 0 es domingo
        return false;
    } else {
        return (holidays.isHoliday(date) === false);
    }
}

/**
 * Comprueba si un intervalo de tiempo está completamente contenido dentro de horario escolar.
 * @param {Date} beginDateTime 
 * @param {number} durationMinutes 
 */
function isIntervalInSchoolTime(beginDateTime, durationMinutes) {
    const endDateTime = new Date(beginDateTime);
    endDateTime.setMinutes(endDateTime.getMinutes() + durationMinutes);
    const beginDateTimeHours = beginDateTime.getHours() + (beginDateTime.getMinutes() / 60);
    const endDateTimeHours = endDateTime.getHours() + (endDateTime.getMinutes() / 60); 
    if(durationMinutes > (SCHOOL_TIME_END - SCHOOL_TIME_BEGIN) * 60) { // No puede estar dentro del horario escolar si dura más que éste
        return false;
    }
    if(endDateTime.getDate() !== beginDateTime.getDate()) { // Lo mismo podemos decir si atraviesa la media noche
        return false;
    }
    if(!isWorkDay(beginDateTime)) {
        return false;
    }
    return (beginDateTimeHours >= SCHOOL_TIME_BEGIN && endDateTimeHours < SCHOOL_TIME_END);
}

/**
 * Comprueba si un intervalo de tiempo está completamente fuera del horario escolar.
 * @param {Date} beginDateTime 
 * @param {number} durationMinutes 
 */
function isIntervalOutsideSchoolTime(beginDateTime, durationMinutes) {
    const endDateTime = new Date(beginDateTime);
    endDateTime.setMinutes(endDateTime.getMinutes() + durationMinutes);
    const beginDateTimeHours = beginDateTime.getHours() + (beginDateTime.getMinutes() / 60);
    const endDateTimeHours = endDateTime.getHours() + (endDateTime.getMinutes() / 60); 
    if(endDateTime.getDate() === beginDateTime.getDate()) {
        if(!isWorkDay(beginDateTime)) {
            return true;
        }
        return (beginDateTimeHours >= SCHOOL_TIME_END || endDateTimeHours < SCHOOL_TIME_BEGIN);
    } else {
        const beginDayIsWork = isWorkDay(beginDateTime);
        const endDayIsWork = isWorkDay(endDateTime);
        if(!beginDayIsWork && !endDayIsWork) {
            return true;
        } else if(beginDayIsWork && endDayIsWork) {
            return beginDateTimeHours >= SCHOOL_TIME_END && endDateTimeHours < SCHOOL_TIME_BEGIN;
        } else if(endDayIsWork) {
            return endDateTimeHours < SCHOOL_TIME_BEGIN;
        } else {
            return beginDateTimeHours >= SCHOOL_TIME_END;
        }
    }
}

/**
 * Comprueba si dos intervalos de tiempo se intersecan o no.
 * @param {Date} beginDateTime1 
 * @param {number} durationMinutes1 
 * @param {Date} beginDateTime2 
 * @param {number} durationMinutes2 
 * @returns {boolean}
 */
function doIntervalsIntersect(beginDateTime1, durationMinutes1, beginDateTime2, durationMinutes2) {
    const endDateTime1 = new Date(beginDateTime1);
    const endDateTime2 = new Date(beginDateTime2);
    endDateTime1.setMinutes(endDateTime1.getMinutes() + durationMinutes1);
    endDateTime2.setMinutes(endDateTime2.getMinutes() + durationMinutes2);
    
    const [beginTimestamp1, endTimestamp1, beginTimestamp2, endTimestamp2] 
        = [beginDateTime1, endDateTime1, beginDateTime2, endDateTime2].map(date => date.getTime());

    if(beginTimestamp1 < beginTimestamp2) {
        return (endTimestamp1 > beginTimestamp2)
    } else {
        return (endTimestamp2 > beginTimestamp1)
    }
}

/**
 * Obtiene una lista con solamente los tiempos de todas las tareas de un estudiante
 * @param {number} studentId 
 * @returns {Promise<Array<{
 *  id: number,
 *  beginDateTime: Date,
 *  duration: string
 * }>>}
 */
async function getStudentTasksTimes(studentId) {
    const QUERY = `SELECT
        t.task_id,
        ADDTIME(CAST(o.begin_date AS DATETIME), t.begin_time) begin_timestamp,
        t.duration
    FROM 
        ma_tasks t LEFT JOIN ma_oneshot_tasks o 
        ON t.task_id = o.task_id
    WHERE t.assigned_student_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId]);
    return rows.map(row => { return { id: row.task_id, beginDateTime: row.begin_timestamp, duration: row.duration }; });
} 

/**
 * Comprueba si una tarea que se va a crear tiene solapamientos con tareas existentes
 * @param {number} studentId 
 * @param {Date} beginDateTime 
 * @param {number} durationMinutes 
 * @param {number | undefined} excludeTaskId
 */
async function doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes, excludeTaskId) {
    let allTasks = await getStudentTasksTimes(studentId);
    if(excludeTaskId !== undefined) {
        allTasks = allTasks.filter(task => (task.id !== excludeTaskId));
    }
    for(const taskRow of allTasks) {
        const { 
            beginDateTime: otherTaskBeginDateTime,
            duration: otherTaskDurationStr
        } = taskRow;
        const [tmpHours, tmpMinutes, ..._] = otherTaskDurationStr.split(':');
        const otherTaskDurationMinutes = Number(tmpHours) * 60 + Number(tmpMinutes);
        if(doIntervalsIntersect(
            beginDateTime, durationMinutes,
            otherTaskBeginDateTime, otherTaskDurationMinutes
        )) {
            return true;
        }
    }
    return false;
}

/**
 * Crea una tarea individual para un estudiante dado con la información proporcionada.
 * @param {number} studentId 
 * @param {number} authorId 
 * @param {TaskCreationData} taskCreationData 
 * @param {'offschool' | 'onschool' | null} timeRestriction Cambia la restricción: Si es `'offschool'`, la tarea debe estar fuera del horario escolar; si es `'onschool'`, debe estar dentro.
 * @returns {Promise<number | 'intersect' | 'schooltime'>}
 */
export async function createNewStudentTask(studentId, authorId, taskCreationData, timeRestriction) {
    const {beginTime: beginDateTime, ...filteredCreationData} = taskCreationData;
    const [beginDate, beginTime] = separateDateTime(beginDateTime);
    
    const [hoursStr, minutesStr, ..._] = filteredCreationData.duration.split(':');
    const durationMinutes = Number(hoursStr) * 60 + Number(minutesStr);

    if(
        (timeRestriction === 'onschool' && !isIntervalInSchoolTime(beginDateTime, durationMinutes))
        || (timeRestriction === 'offschool' && !isIntervalOutsideSchoolTime(beginDateTime, durationMinutes))
    ) {
        return 'schooltime';
    }
    if(await doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes)) {
        return 'intersect';
    }

    const genericTaskCreationData = { ...filteredCreationData, beginTime };

    const taskId = await createNewGenericTask(studentId, authorId, genericTaskCreationData);
    await makeTaskOneshot(taskId, beginDate);
    return taskId;
}

/**
 * Obtiene la información sobre los usuarios de una tarea, si ésta existe
 * @param {number} taskId 
 * @returns {Promise<{ studentId: number, authorId: number } | null>}
 */
export async function getTaskUserInfo(taskId) {
    const QUERY = `SELECT assigned_student_id, author_user_id FROM ma_tasks WHERE task_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId])
    if(rows.length !== 1) {
        return null;
    }
    /** @type {{ assigned_student_id: number, author_user_id: number }} */
    const { assigned_student_id: studentId, author_user_id: authorId } = rows[0]
    return { studentId, authorId };
}

/**
 * Obtiene el tipo de una tarea (`'oneshot'` ó `'recurrent'`), si existe y lo tiene.
 * @param {number} taskId 
 */
export async function getTaskType(taskId) {
    const QUERY = 
    `SELECT
        CASE
            WHEN o.task_id IS NOT NULL THEN 'oneshot'
            WHEN r.task_id IS NOT NULL then 'recurrent'
            ELSE '--'
        END AS 'task_type'
    FROM ma_tasks t
    LEFT JOIN ma_oneshot_tasks o ON o.task_id = t.task_id
    LEFT JOIN ma_recurrent_tasks r ON r.task_id = t.task_id
    WHERE t.task_id = ?`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    if(rows.length !== 1) {
        return null;
    } else {
        /** @type {'oneshot' | 'recurrent' | '--'} */
        const typeStr = rows[0].task_type
        if(typeStr === '--') {
            return null;
        } else {
            return typeStr;
        }
    }
}

/**
 * Obtiene un _array_ con los pasos de una tarea, en orden de hora.
 * @param {number} taskId 
 */
async function getTaskSteps(taskId) {
    const QUERY = `SELECT
        s.step_name,
        s.relative_begin_time,
        s.relative_end_time
    FROM ma_task_steps s
    WHERE s.task_id = ?
    ORDER BY s.relative_begin_time;`;
    /** @type {[{ step_name: string, relative_begin_time: string, relative_end_time: string }[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    return rows.map(row => {
        return { step: row.step_name, beginTime: row.relative_begin_time, endTime: row.relative_end_time };
    });
}

/**
 * Obtiene los datos detallados de una tarea dada.
 * @typedef {{
 *  name: string,
 *  forStudent: number,
 *  by: number,
 *  thumbnail: Buffer | null,
 *  descriptionMode: 'txt' | 'pictogram' | 'audio',
 *  description: Buffer | null,
 *  beginTime: Date,
 *  duration: string,
 *  steps: Array<{ step: string, beginTime: string, endTime: string }>
 * }} TaskData
 * @param {number} taskId 
 * @returns {Promise<TaskData | null>}
 */
export async function getTaskData(taskId) {
    const QUERY = `SELECT
            t.title,
            t.assigned_student_id,
            t.author_user_id,
            t.title,
            t.thumbnail,
            t.description_mode,
            t.task_description,
            ADDTIME(CAST(o.begin_date AS DATETIME), t.begin_time) begin_timestamp,
            t.duration
    FROM ma_tasks t JOIN ma_oneshot_tasks o ON t.task_id = o.task_id
    WHERE t.task_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    if(rows.length !== 1) {
        return null;
    }
    const taskSteps = await getTaskSteps(taskId);
    const taskDataRow = rows[0];
    return {
        name: taskDataRow.title,
        forStudent: taskDataRow.assigned_student_id,
        by: taskDataRow.author_user_id,
        thumbnail: (taskDataRow.thumbnail === null ? null : taskDataRow.thumbnail.toString('base64')),
        descriptionMode: taskDataRow.description_mode,
        description: (taskDataRow.task_description === null ? null : taskDataRow.task_description.toString('base64')),
        beginTime: taskDataRow.begin_timestamp,
        duration: taskDataRow.duration,
        steps: taskSteps
    };
}

/**
 * Comprueba si el inicio y el fin de un paso que se quiere añadir a una tarea superan la duración de dicha tarea.
 * @param {number} taskId 
 * @param {number} beginTimeMinutes 
 * @param {number} endTimeMinutes 
 */
async function doesTaskStepExitBounds(taskId, beginTimeMinutes, endTimeMinutes) {
    /** @type {string} */ const taskDuration = (await getDbPool()
        .query(`SELECT duration FROM ma_tasks WHERE task_id = ?`, [taskId]))
        [0][0]
        .duration;
    const [taskDurationHoursStr, taskDurationMinutesStr, ..._] = taskDuration.split(':');
    const taskDurationMinutes = Number(taskDurationHoursStr) * 60 + Number(taskDurationMinutesStr);
    return (beginTimeMinutes < 0 || beginTimeMinutes > taskDurationMinutes 
            || endTimeMinutes < 0 || endTimeMinutes > taskDurationMinutes);
}

/**
 * Comprueba si el inicio y el fin de un paso que se quiere añadir a una tarea causa que el paso se solape con otros preexistentes.
 * @param {number} taskId 
 * @param {string} beginTime 
 * @param {string} endTime 
 */
async function doesTaskStepIntersectPreexisting(taskId, beginTimeMinutes, endTimeMinutes) {
    const otherTasks = (await getTaskSteps(taskId)).map(task => {
        const [beginHoursStr, beginMinutesStr, ..._b] = task.beginTime.split(':');
        const [endHoursStr, endMinutesStr, ..._e] = task.endTime.split(':');
        const beginTimeMinutes = Number(beginHoursStr) * 60 + Number(beginMinutesStr);
        const endTimeMinutes = Number(endHoursStr) * 60 + Number(endMinutesStr);
        return {
            begin: beginTimeMinutes,
            end: endTimeMinutes
        }
    }); // otherTasks está ordenada con respecto a los tiempos de inicio. TODO: hacer algo con respecto a eso

    const lastBeginBeforeTask = otherTasks.findLast(otherTask => (otherTask.begin <= beginTimeMinutes));
    if(lastBeginBeforeTask !== undefined && lastBeginBeforeTask.end > beginTimeMinutes) {
        return true;
    }
    const firstEndAfterTask = otherTasks.find(otherTask => (otherTask.end >= endTimeMinutes));
    if(firstEndAfterTask !== undefined && firstEndAfterTask.begin < endTimeMinutes) {
        return true;
    }

    return false;
}

/**
 * Añade un paso nuevo a una tarea existente.
 * @param {number} taskId 
 * @param {string} step 
 * @param {string} beginTime 
 * @param {string} endTime 
 */
export async function addTaskStep(taskId, step, beginTime, endTime) {
    const [beginHoursStr, beginMinutesStr, ..._b] = beginTime.split(':');
    const [endHoursStr, endMinutesStr, ..._e] = endTime.split(':');
    const beginTimeMinutes = Number(beginHoursStr) * 60 + Number(beginMinutesStr);
    const endTimeMinutes = Number(endHoursStr) * 60 + Number(endMinutesStr);
    if(await doesTaskStepExitBounds(taskId, beginTimeMinutes, endTimeMinutes)) {
        return 'invalid';
    }
    if(await doesTaskStepIntersectPreexisting(taskId, beginTimeMinutes, endTimeMinutes)) {
        return 'invalid';
    }

    const QUERY = `INSERT INTO ma_task_steps (task_id, step_name, relative_begin_time, relative_end_time) VALUES (?, ?, ?, ?);`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId, step, beginTime, endTime]);
    return (result.affectedRows > 0); // Esto debería ser siempre cierto
}

/**
 * Elimina un paso existente de una tarea
 * @param {number} taskId 
 * @param {string} stepName 
 */
export async function removeTaskStep(taskId, stepName) {
    const QUERY = `DELETE from ma_task_steps WHERE task_id = ? AND step_name = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId, stepName]);
    return (result.affectedRows > 0);
}

/**
 * Elimina todos los pasos de una tarea antes de eliminarla.
 * @param {number} taskId 
 */
export async function clearTaskSteps(taskId) {
    const QUERY = `DELETE from ma_task_steps WHERE task_id = ?;`;

    const _ = await getDbPool().execute(QUERY, [taskId]);
}

/**
 * Elimina una tarea individual de la base de datos, incluidos sus pasos
 * @param {number} taskId 
 */
export async function removeTask(taskId) {
    await clearTaskSteps(taskId);

    const ONESHOT_REMOVAL_QUERY = `DELETE from ma_oneshot_tasks WHERE task_id = ?;`;
    const GENERAL_REMOVAL_QUERY = `DELETE from ma_tasks WHERE task_id = ?;`;

    const [oneshotResult, _o] = await getDbPool().execute(ONESHOT_REMOVAL_QUERY, [taskId]);
    if(oneshotResult.affectedRows === 0) {
        return false;
    } 
    const [result, _g] = await getDbPool().execute(GENERAL_REMOVAL_QUERY, [taskId]);
    return (result.affectedRows > 0);
}

/**
 * Modifica la información de una tarea dada
 * @param {number} taskId 
 * @param {TaskChanges} taskChanges 
 */
export async function setTaskData(taskId, taskChanges) {
    const updateData = {
        title: taskChanges.name,
        thumbnail: taskChanges.thumbnail,
        description_mode: taskChanges.descriptionMode,
        task_description: taskChanges.description
    };
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_tasks SET ${queryUpdatePart} WHERE task_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, taskId]);
        return (result.affectedRows > 0);
    }
    return false;
}

/**
 * Cambia una tarea entre completada y no completada.
 * @param {number} taskId 
 */
export async function toggleTaskCompletion(taskId) {
    const QUERY = `UPDATE ma_oneshot_tasks SET completed = NOT completed WHERE task_id = ?;`
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    return (result.affectedRows > 0);
}