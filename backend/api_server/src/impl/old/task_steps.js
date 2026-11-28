import { getDbPool } from "../db_pool.js";
import { getTaskType } from "./tasks.js";

/**
 * Obtiene un _array_ con los pasos de una tarea, en orden de hora.
 * @param {number} taskId 
 * @returns {Promise<Array<{
 *  step: string,
 *  beginTime: string,
 *  endTime: string,
 *  completed?: boolean
 * }>>}
 */
export async function getTaskSteps(taskId) {
    const taskType = await getTaskType(taskId);
    const QUERY = `SELECT
        s.step_name,
        s.relative_begin_time,
        s.relative_end_time
        ${taskType === 'oneshot' ? ', s.completed' : ''}
    FROM ma_task_steps s
    WHERE s.task_id = ?
    ORDER BY s.relative_begin_time;`;
    /** @type {[{ step_name: string, relative_begin_time: string, relative_end_time: string, completed?: boolean }[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    return rows.map(row => {
        const transformedRow = { 
            step: row.step_name, 
            beginTime: row.relative_begin_time, 
            endTime: row.relative_end_time,
        };
        if(row.completed !== undefined) {
            transformedRow.completed = row.completed
        }
        return transformedRow;
    });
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
 * Añade todos los pasos dados a la tarea en un _bulk insert_. 
 * **NO COMPRUEBA QUE LOS PASOS NO SE SOLAPEN NI QUE ESTÉN DENTRO DEL HORARIO**.
 * @param {number} taskId 
 * @param {Array<{
 *  step: string,
 *  beginTime: string,
 *  endTime: string
 * }>} steps 
 */
export async function addTaskStepsUnchecked(taskId, steps) {
    if(steps.length === 0) {
        return true;
    }
    const QUERY = `INSERT INTO ma_task_steps (task_id, step_name, relative_begin_time, relative_end_time) VALUES ?;`;
    const stepInsertValues = steps.map(step => [taskId, step.step, step.beginTime, step.endTime]);
    const [result, _] = await getDbPool().execute(QUERY, stepInsertValues);
    return (result.affectedRows > 0);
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
 * 
 * @param {number} taskId 
 * @param {string} stepName 
 */
export async function toggleTaskStepCompletion(taskId, stepName) {
    const QUERY = `UPDATE ma_task_steps SET completed = NOT completed WHERE task_id = ? AND step_name = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId, stepName]);
    return (result.affectedRows > 0);
}