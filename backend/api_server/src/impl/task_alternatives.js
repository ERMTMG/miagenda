import { getDbPool } from "../db_pool.js";

/**
 * Añade la asociación entre una tarea y su alternativa
 * @param {number} taskId 
 * @param {number} alternativeId 
 */
export async function addTaskAlternative(taskId, alternativeId) {
    const QUERY = `INSERT INTO ma_alternate_tasks (primary_task_id, alternate_task_id) VALUES (?, ?);`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId, alternativeId]);
    return (result.affectedRows > 0);
}

/**
 * Obtiene el identificador de la alternativa para una tarea; si no existe alternativa, devuelve `null`.
 * @param {number} taskId 
 * @returns {Promise<number | null>}
 */
export async function getTaskAlternativeId(taskId) {
    const QUERY = `SELECT a.alternate_task_id FROM ma_alternate_tasks a WHERE a.primary_task_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [taskId]);
    if(rows.length !== 1) {
        return null;
    } else {
        return rows[0].alternate_task_id;
    }
}

/**
 * Cambia la alternativa de una tarea a otra, quitando la asocicación que tuviera antes. Si antes no tenía alternativa, no hace nada.
 * @param {number} taskId 
 * @param {number} alternativeId 
 */
export async function replaceTaskAlternative(taskId, alternativeId) {
    const QUERY = `UPDATE ma_alternate_tasks a SET alternate_task_id = ? WHERE primary_task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [alternativeId, taskId]);
    return (result.affectedRows > 0);
}

/**
 * Elimina la asociación de alternativa cuyo origen es la tarea dada. Si antes no tenía alternativa, no hace nada.
 * @param {number} taskId 
 */
export async function removeTaskAlternativeAssociation(taskId) {
    const QUERY = `DELETE FROM ma_alternate_tasks WHERE primary_task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [taskId]);
    return (result.affectedRows > 0);
}