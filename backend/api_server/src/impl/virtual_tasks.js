import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { VirtualTaskChanges, VirtualTaskCreationData } from "../routes/tutor/virtual_tasks.js";
import { getClassMemberList, getClassName } from "./class_management.js";
import { doesTaskIntersectPreexisting, hhmmssToMinutes } from "./tasks.js";
import { getUserRole } from "./user_management.js";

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
 * Transforma una fila de salida de la base de datos correspondiente a una tarea virtual a formato JSON estándar.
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
 * Obtiene la lista de tareas virtuales creadas por un tutor dado, para una clase o un alumno dados.
 * @param {'class' | 'student'} forType Si se desea obtener la lista de tareas para una clase o para un alumno.
 * @param {number} id El identificador de la clase (si `forType === 'class'`) ó alumno (si `forType === 'student'`) cuyas tareas virtuales se quieren obtener.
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
        AND v.author_user_id = ?
        AND NOT EXISTS (
            SELECT 1 FROM ma_vt_alternative_tasks a WHERE a.alternative_vt_id = v.vt_id
        );`;
    
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [id, tutorId]);
    return rows.map(convertVirtualTaskRow);
}

/**
 * Crea una nueva tarea virtual para un alumno o clase. 
 * @param {number} tutorId 
 * @param {'class' | 'student'} forType Si se desea asignar la tarea a una clase entera o a un alumno.
 * @param {number} id El identificador de la clase (si `forType === 'class'`) ó alumno (si `forType === 'student'`) a quien se quiere asignar la tarea.
 * @param {VirtualTaskCreationData} virtualTaskCreationData 
 * @returns {Promise<number>} Devuelve el identificador de la tarea nuevamente creada.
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
 * Obtiene las tareas virtuales asignadas a un alumno (ya sea directamente o por una de sus clases) que tienen ocurrencia en un día específico de la semana.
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
            OR EXISTS (SELECT 1 FROM ma_class_members c WHERE c.member_id = ? AND c.class_id = v.assigned_class_id)
        ) 
        AND FIND_IN_SET(?, v.routine_weekdays)
        AND NOT EXISTS (
            SELECT 1 FROM ma_vt_alternative_tasks a WHERE a.alternative_vt_id = v.vt_id
        );`;
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [studentId, studentId, day]);
    return rows.map(convertVirtualTaskRow);
}

/**
 * Obtiene todos los detalles de una tarea virtual, incluidos pasos y tarea alternativa.
 * @param {number} virtualTaskId 
 * @returns {Promise<{
 *  title: string,
 *  thumbnail: string?,
 *  beginTime: string,
 *  duration: string,
 *  weekdays: string, 
 *  assignedClassName?: string,
 *  steps?: VirtualTaskStep[]
 *  alternativeVtId?: number
 * } | null>}
 */
export async function getVirtualTaskDetails(virtualTaskId) {
    const QUERY = `SELECT 
        v.assigned_class_id,
        v.title,
        v.thumbnail,
        v.begin_time,
        v.duration,
        v.routine_weekdays
    FROM ma_virtual_tasks v 
    WHERE v.vt_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [virtualTaskId]);
    if(rows.length !== 1) {
        return null;
    }
    /** @type {{ [k: string]: string, thumbnail: Buffer?, assigned_class_id: number? }} */ 
    const rawData = rows[0];
    const output = {
        title: rawData.title,
        thumbnail: rawData.thumbnail === null ? null : rawData.thumbnail.toString('base64'),
        beginTime: rawData.begin_time,
        duration: rawData.duration,
        weekdays: rawData.routine_weekdays
    };
    if(rawData.assigned_class_id !== null) {
        const className = await getClassName(rawData.assigned_class_id);
        output.assignedClassName = className;
    }
    const steps = await getVirtualTaskSteps(virtualTaskId);
    if(steps.length > 0) {
        output.steps = steps;
    }
    const alternativeVtId = await getVirtualTaskAlternative(virtualTaskId);
    if(alternativeVtId !== null) {
        output.alternativeVtId = alternativeVtId;
    }
    return output;
}

/**
 * Obtiene una lista de los pasos de una tarea virtual dada, ordenados por su tiempo
 * @typedef {{
 *  stepName: string,
 *  pictogramId: string,
 *  beginTime?: string,
 *  endTime?: string
 * }} VirtualTaskStep
 * @param {number} virtualTaskId 
 * @returns {Promise<VirtualTaskStep[]>}
 */
async function getVirtualTaskSteps(virtualTaskId) {
    const QUERY = `SELECT
        s.step_name,
        s.pictogram_id,
        s.begin_relative_time,
        s.end_relative_time,
        s.video_link
    FROM ma_vt_steps s
    WHERE s.vt_id = ?
    ORDER BY s.begin_relative_time, s.step_name;`;
    const [rows, _] = await getDbPool().query(QUERY, [virtualTaskId]);
    return rows.map((row) => {
        const transformedRow = {
            stepName: row.step_name,
            pictogramId: row.pictogram_id,
        }
        if(row.begin_relative_time !== null && row.end_relative_time !== null) {
            transformedRow.beginTime = row.begin_relative_time;
            transformedRow.endTime   = row.end_relative_time;
        }
        if(row.video_link !== null) {
            transformedRow.videoLink = row.video_link;
        }
        return transformedRow;
    });
}

/**
 * Obtiene el identificador de la tarea alternativa asignada a una tarea virtual.
 * @param {number} virtualTaskId 
 * @returns {Promise<number | null>} Devuelve `null` si la tarea dada no existe o bien si no tiene alternativa. 
 * TODO: diferenciar ambos casos
 */
async function getVirtualTaskAlternative(virtualTaskId) {
    const QUERY = `SELECT a.alternative_vt_id FROM ma_vt_alternative_tasks a WHERE a.original_vt_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [virtualTaskId]);
    if(rows.length !== 1) {
        return null;
    }
    return Number(rows[0].alternative_vt_id);
}

/**
 * Comprueba si un usuario tiene acceso para ver una tarea virtual o no; es decir, 
 * si es un alumno al que la tarea ha sido asignada directa o indirectamente o si 
 * es el tutor autor de la tarea.
 * @param {number} userId 
 * @param {number} virtualTaskId 
 */
export async function canUserSeeVirtualTask(userId, virtualTaskId) {
    const userRole = await getUserRole(userId);
    if(userRole === UserRole.STUDENT) {
        const QUERY = `SELECT v.assigned_class_id, v.assigned_student_id FROM ma_virtual_tasks v WHERE v.vt_id = ?;`;
        const [rows, _] = await getDbPool().query(QUERY, [virtualTaskId]);
        if(rows.length !== 1) {
            return false;
        }
        /** @type {number | null} */ const assignedStudentId = rows[0].assigned_student_id;
        /** @type {number | null} */ const assignedClassId = rows[0].assigned_class_id;
        if(assignedStudentId === null) {
            if(assignedClassId === null) return false;
            const assignedClassMembers = await getClassMemberList(assignedClassId);
            return (assignedClassMembers.indexOf(userId) !== -1);
        } else {
            return (assignedStudentId === userId);
        }
    } else if(userRole === UserRole.PROFESSIONAL || userRole === UserRole.FAMILY_TUTOR) {
        const QUERY = `SELECT v.author_user_id FROM ma_virtual_tasks v WHERE v.vt_id = ?;`;
        const [rows, _] = await getDbPool().query(QUERY, [virtualTaskId]);
        if(rows.length !== 1) {
            return false;
        }
        return (Number(rows[0].author_user_id) === userId);
    } else {
        return false;
    }
}


/**
 * Convierte una fecha `YYYY-MM-DD` y hora local española `HH:mm:ss`
 * al instante UTC real (`Date`), respetando CET (UTC+1) y CEST (UTC+2).
 * @param {string} forDay
 * @param {string} beginTime
 * @returns {Date}
 */
function madridLocalToUtcDate(forDay, beginTime) {
    const [y, m, d] = forDay.split('-').map(Number);
    const [hh = 0, mm = 0, ss = 0] = beginTime.split(':').map(Number);
    const utcGuess = new Date(Date.UTC(y, m - 1, d, hh, mm, ss));
    if (Number.isNaN(utcGuess.getTime())) return utcGuess;

    const parts = new Intl.DateTimeFormat('en-CA', {
        timeZone: 'Europe/Madrid',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit',
        second: '2-digit',
        hourCycle: 'h23',
    }).formatToParts(utcGuess);

    const getPart = (type) => Number(parts.find((p) => p.type === type)?.value ?? 0);
    const madridAsUtcMs = Date.UTC(
        getPart('year'),
        getPart('month') - 1,
        getPart('day'),
        getPart('hour'),
        getPart('minute'),
        getPart('second')
    );
    const offsetMs = madridAsUtcMs - utcGuess.getTime();
    return new Date(utcGuess.getTime() - offsetMs);
}

/**
 * Incorpora una tarea virtual en un día específico para un estudiante. 
 * @param {number} virtualTaskId 
 * @param {string} forDay El día en que la tarea se quiere instanciar, en formato `YYYY-mm-dd`.
 * @param {number} studentId 
 * @returns {Promise<number | 'date' | 'invalid' | 'intersect'>} Se devuelve el identificador de la tarea real creada, o bien un código de error:
 * - `date`: La fecha dada es inválida, ya sea por un fallo de formato o porque la tarea virtual no puede ocurrir en el día de la semana que indica la fecha.
 * - `invalid`: La tarea virtual referenciada no existe
 * - `intersect`: La tarea que se crearía se solaparía con otra existente en el horario del alumno.
 */
export async function realizeVirtualTask(virtualTaskId, forDay, studentId) {
    const virtualTaskDetails = await getVirtualTaskDetails(virtualTaskId);
    if(virtualTaskDetails === null) {
        return 'invalid';
    }
    const { title, thumbnail, beginTime, duration, weekdays } = virtualTaskDetails;
    const dayDate = new Date(`${forDay}T12:00:00.000Z`);
    const beginDateTime = madridLocalToUtcDate(forDay, beginTime);
    if(Number.isNaN(dayDate.getTime()) || Number.isNaN(beginDateTime.getTime())) {
        return 'date';
    }
    let weekDay = '';
    switch (dayDate.getUTCDay()) {
        case 0: weekDay = 'D'; break;
        case 1: weekDay = 'L'; break;
        case 2: weekDay = 'M'; break;
        case 3: weekDay = 'X'; break;
        case 4: weekDay = 'J'; break;
        case 5: weekDay = 'V'; break;
        default: weekDay = 'S'; break;
    }
    if(!weekdays.includes(weekDay)) {
        return 'date';
    }
    const durationMinutes = hhmmssToMinutes(duration);
    const [intersectionCheck, _0] = await doesTaskIntersectPreexisting(studentId, beginDateTime, durationMinutes);
    if(intersectionCheck) {
        return 'intersect';
    }
    const QUERY = `INSERT INTO ma_student_tasks
        (student_id, title, thumbnail, begin_date_time, duration, origin_vt_id)
    VALUES 
        (?, ?, ?, ?, ?, ?)`;
    const [result, _1] = await getDbPool().execute(QUERY, [
        studentId,
        title,
        (thumbnail === null) ? null : Buffer.from(thumbnail, 'base64'),
        beginDateTime,
        duration,
        virtualTaskId
    ]);
    return result.insertId;
}

/**
 * Comprueba si un paso nuevo a añadir solapa con los pasos existentes de una tarea.
 * @param {number} virtualTaskId 
 * @param {{ beginTime: string, endTime: string }} beginEndTimes 
 */
async function doesVtStepIntersectPreexisting(virtualTaskId, beginEndTimes) {
    const [beginTimeMinutes, endTimeMinutes] = [beginEndTimes.beginTime, beginEndTimes.endTime].map(hhmmssToMinutes);
    const otherTasks = (await getVirtualTaskSteps(virtualTaskId))
        .filter(task => (task.beginTime !== undefined))
        .map(/** @param {VirtualTaskStep & {beginTime: string, endTime: string}} task */ (task) => {
            return {
                begin: hhmmssToMinutes(task.beginTime),
                end: hhmmssToMinutes(task.endTime),
            };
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
 * Añade un nuevo paso para una tarea virtual con la información dada..
 * @param {number} virtualTaskId 
 * @param {string} stepName 
 * @param {string} pictogramId 
 * @param {{ beginTime: string, endTime: string } | null} beginEndTimes O bien especifica los tiempos relativos de inicio y fin en un objeto,
 * o bien es `null` para especificar un paso sin tiempo.
 * @param {string?} videoLink 
 */
export async function addVirtualTaskStep(virtualTaskId, stepName, pictogramId, beginEndTimes, videoLink) {
    const specifiesTime = beginEndTimes !== null;
    if(specifiesTime && (await doesVtStepIntersectPreexisting(virtualTaskId, beginEndTimes))) {
        return 'intersect';
    }

    const QUERY = `INSERT INTO 
        ma_vt_steps (vt_id, step_name, pictogram_id, begin_relative_time, end_relative_time, video_link) 
    VALUES 
        (?, ?, ?, ?, ?, ?);`;
    const [result, _] = await getDbPool().execute(QUERY, [
        virtualTaskId, 
        stepName, 
        pictogramId, 
        (specifiesTime ? beginEndTimes.beginTime : null), 
        (specifiesTime ? beginEndTimes.endTime : null),
        videoLink
    ]);
    return (result.affectedRows > 0);
}

/**
 * Elimina un paso específico de alguna tarea virtual
 * @param {number} virtualTaskId 
 * @param {string} stepName 
 * @returns {Promise<boolean>} Devuelve `true` solo si el paso existía en primer lugar,
 */
export async function removeVirtualTaskStep(virtualTaskId, stepName) {
    const QUERY = `DELETE FROM ma_vt_steps WHERE vt_id = ? AND step_name = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [virtualTaskId, stepName]);
    return (result.affectedRows > 0);
}

/**
 * Comprueba si dos tareas son compatibles para que una sea alternativa de la otra; deben tener el mismo autor, la misma extensión y frecuencia, y la misma clase o estudiante asignado.
 * @param {number} virtualTaskId 
 * @param {number} alternativeTaskId 
 * @returns {Promise<boolean>}
 */
async function checkTasksAlternativeCompatibility(virtualTaskId, alternativeTaskId) {
    const QUERY = `SELECT 
        a.assigned_class_id <=> b.assigned_class_id AS class_id_equal,
        a.assigned_student_id <=> b.assigned_student_id AS student_id_equal,
        a.author_user_id = b.author_user_id AS author_id_equal,
        a.begin_time = b.begin_time AS begin_time_equal,
        a.duration = b.duration AS duration_equal,
        a.routine_weekdays <=> b.routine_weekdays AS weekdays_equal
    FROM
        ma_virtual_tasks a JOIN ma_virtual_tasks b 
    WHERE 
        a.vt_id = ? AND b.vt_id = ?;`;
    const [result, _] = await getDbPool().query(QUERY, [virtualTaskId, alternativeTaskId]);
    if(result.length !== 1) {
        return false;
    }
    return Boolean(
        result[0].class_id_equal
     && result[0].student_id_equal
     && result[0].author_id_equal
     && result[0].begin_time_equal
     && result[0].duration_equal
     && result[0].weekdays_equal
    );
}

/**
 * Asigna una tarea virtual como alternativa de otra. 
 * @param {number} virtualTaskId 
 * @param {number} alternativeTaskId 
 */
export async function setVirtualTaskAlternative(virtualTaskId, alternativeTaskId) {
    if(!(await checkTasksAlternativeCompatibility(virtualTaskId, alternativeTaskId))) {
        return false;
    }
    const QUERY = `
    INSERT INTO ma_vt_alternative_tasks 
        (original_vt_id, alternative_vt_id) 
    VALUES (?, ?)
    ON DUPLICATE KEY 
        UPDATE alternative_vt_id = VALUES(alternative_vt_id);`;
    try {
        const [result, _] = await getDbPool().execute(QUERY, [virtualTaskId, alternativeTaskId]);
        return true;
    } catch(e) {
        return null;
    }
}

/**
 * Elimina la asignación de tarea alternativa a una tarea virtual específica.
 * @param {number} virtualTaskId 
 */
export async function clearVirtualTaskAlternative(virtualTaskId) {
    const QUERY = `DELETE FROM ma_vt_alternative_tasks WHERE original_vt_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [virtualTaskId]);
    return (result.affectedRows > 0);
}

/**
 * Elimina todos los pasos intermedios de una tarea virtual, para poder eliminarla.
 * @param {number} virtualTaskId 
 */
export async function clearAllVirtualTaskSteps(virtualTaskId) {
    const QUERY = `DELETE FROM ma_vt_steps WHERE vt_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [virtualTaskId]);
    return (result.affectedRows > 0);
}

/**
 * Elimina una tarea virtual de la base de datos, también eliminando todas sus alternativas.
 * @param {number} virtualTaskId 
 */
export async function removeVirtualTask(virtualTaskId) {
    const idsToDelete = [];
    const visited = new Set();
    let currentId = virtualTaskId;

    while (currentId !== null && !visited.has(currentId) && idsToDelete.length < 20) {
        visited.add(currentId);
        idsToDelete.push(currentId);
        currentId = await getVirtualTaskAlternative(currentId);
    }

    let mainDeleted = false;
    for (let i = idsToDelete.length - 1; i >= 0; i--) {
        const id = idsToDelete[i];
        await getDbPool().execute(
            `DELETE FROM ma_vt_alternative_tasks WHERE original_vt_id = ? OR alternative_vt_id = ?;`,
            [id, id]
        );
        await getDbPool().execute(
            `UPDATE ma_student_tasks SET origin_vt_id = NULL WHERE origin_vt_id = ?;`,
            [id]
        );
        await clearAllVirtualTaskSteps(id);
        const [result, _] = await getDbPool().execute(
            `DELETE FROM ma_virtual_tasks WHERE vt_id = ?;`,
            [id]
        );
        if (id === virtualTaskId) {
            mainDeleted = (result.affectedRows > 0);
        }
    }

    return mainDeleted;
}

/**
 * Modifica los datos de una tarea virtual.
 * @param {number} virtualTaskId 
 * @param {VirtualTaskChanges} changes 
 */
export async function setVirtualTaskData(virtualTaskId, changes) {
    const updateData = {
        title: changes.title,
        thumbnail: changes.thumbnail,
        routine_weekdays: changes.weekdays
    };
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_virtual_tasks SET ${queryUpdatePart} WHERE vt_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, virtualTaskId]);
        return (result.affectedRows > 0);
    }
    return false;
}