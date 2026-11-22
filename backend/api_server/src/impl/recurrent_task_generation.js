import { getDbPool } from "../db_pool.js";
import { createNewStudentTask } from "./tasks.js";

/**
 * @param {string} weekdaysStr 
 * @returns {Set<number>}
 */
function getNumberWeekdays(weekdaysStr) {
    /** @type {[string, number][]} */ const WEEKDAY_PAIRS = [['L', 1], ['M', 2], ['X', 3], ['J', 4], ['V', 5], ['S', 6], ['D', 7]];
    /** @type {Set<number>} */ const result = new Set([]);
    for(const [weekday, weekdayNum] of WEEKDAY_PAIRS) {
        if(weekdaysStr.includes(weekday)) {
            result.add(weekdayNum);
        }
    }
    return result;
}

/**
 * 
 * @param {string} weekdaysStr 
 * @param {Date} topDate 
 */
function getDaysForWeekdaysUntil(weekdaysStr, topDate) {
    const today = new Date();
    const weekdays = getNumberWeekdays(weekdaysStr);
    /** @type {string[]} */ const result = [];
    today.setHours(0, 0, 0, 0);
    topDate.setHours(0, 0, 0, 0);
    while(today.getTime() <= topDate.getTime()) {
        if(weekdays.has(today.getDay())) {
            const yyyy = today.getFullYear().toString().padStart(4, '0');
            const mm = today.getMonth().toString().padStart(2, '0');
            const dd = today.getDate().toString().padStart(2, '0');
            result.push(`${yyyy}-${mm}-${dd}`);
        }
        today.setDate(today.getDate() + 1);
    }
    return result;
}

/**
 * 
 * @param {number} recurrentTaskId 
 * @param {string} onDate 
 * @param {{
 *  title: string,
 *  authorId: number,
 *  studentId: number,
 *  thumbnail: Buffer?,
 *  descriptionMode: 'txt' | 'pictogram' | 'audio',
 *  description: Buffer?,
 *  beginTime: string,
 *  duration: string
 * }} taskData 
 */
async function generateNewTaskFromRecurrent(recurrentTaskId, onDate, taskData) {
    const fullDateTime = new Date(`${onDate}T${taskData.beginTime}`);
    const newTaskId = await createNewStudentTask(taskData.studentId, taskData.authorId, {
        title: taskData.title,
        thumbnail: taskData.thumbnail,
        descriptionMode: taskData.descriptionMode,
        description: taskData.description,
        beginTime: fullDateTime,
        duration: taskData.duration
    }, null);
    if(newTaskId === 'intersect' || newTaskId === 'schooltime') {
        // TODO: Manejar el error?
        return newTaskId;
    }
    const QUERY = `UPDATE ma_oneshot_tasks SET origin_recurrent_task_id = ? WHERE task_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [recurrentTaskId, newTaskId]);
    if(result.affectedRows === 0) {
        // Esto no debería pasar
        return null;
    }
    return newTaskId;
}
    for(const recurrentTask of allRecurrentTasks) {
        
        // Procesamiento concurrente
        await Promise.all(daysToGenerate.map(async (day) => {
            
        }))
    }

/**
 * 
 * @param {number} recurrentTaskId 
 * @param {string} date 
 */
async function shouldRecurrentTaskBeGenerated(recurrentTaskId, date) {
    const EXISTENCE_QUERY = `SELECT task_id FROM ma_oneshot_tasks WHERE TO_CHAR(begin_date, 'YYYY-MM-DD') = ? AND origin_recurrent_task_id = ?;`;
    const [existenceRows, _e] = await getDbPool().query(EXISTENCE_QUERY, [date, recurrentTaskId]);
    if(existenceRows.length === 1) { // Ya ha sido generada, no hace falta generarla
        return false;
    }
    const DELETION_QUERY = `SELECT 1 FROM ma_deleted_generated_tasks WHERE TO_CHAR(begin_date, 'YYYY-MM-DD') = ? AND recurrent_task_id = ?;`;
    const [deletionRows, _d] = await getDbPool().query(DELETION_QUERY, [date, recurrentTaskId]);
    if(deletionRows.length !== 1) { // Ha sido generada y borrada anteriormente, no hace falta generarla
        return false;
    }
    return true;
}

/**
 * @returns {Promise<Array<{
 *  id: number,
 *  studentId: number,
 *  authorId: number,
 *  title: string,
 *  thumbnail: Buffer?,
 *  descriptionMode: 'txt' | 'pictogram' | 'audio',
 *  description: Buffer?,
 *  beginTime: string,
 *  duration: string,
 *  weekdays: string
 * }>>}
 */
async function getRecurrentTasksData() {
    const QUERY = `SELECT
        r.task_id,
        t.assigned_student_id,
        t.author_user_id,
        t.title,
        t.thumbnail,
        t.description_mode,
        t.task_description,
        t.begin_time,
        t.duration,
        r.recurrence_weekdays
    FROM ma_recurrent_tasks r JOIN ma_tasks t ON r.task_id = t.task_id;`;
    const [rows, _] = await getDbPool().query(QUERY);
    return rows.map((row) => { return {
        id: row.task_id,
        studentId: row.assigned_student_id,
        authorId: row.author_user_id,
        title: row.title,
        thumbnail: row.thumbnail,
        descriptionMode: row.description_mode,
        description: row.task_description,
        beginTime: row.begin_time,
        duration: row.duration,
        weekdays: row.recurrence_weekdays
    }; })
}

export async function generateTasksFromRecurrents() {
    const topDate = new Date();
    topDate.setDate(topDate.getDate() + 8);
    const allRecurrentTasks = await getRecurrentTasksData();

    // Procesamiento concurrente por cada tarea
    await Promise.all(allRecurrentTasks.map(async (recurrentTask) => {
        const { id: recurrentTaskId, weekdays, ...taskData } = recurrentTask;
        const daysToGenerate = getDaysForWeekdaysUntil(weekdays, topDate);
        for(const day of daysToGenerate) {
            if(!(await shouldRecurrentTaskBeGenerated(recurrentTaskId, day))) {
                return;
            }
            // TODO: hay que manejar esto cuando no se crea la tarea?
            const _thisDayResult = await generateNewTaskFromRecurrent(recurrentTaskId, day, taskData); 
        }
    }));
}