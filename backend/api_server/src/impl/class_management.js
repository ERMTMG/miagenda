import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { getUserRole } from "./user_management.js";

/**
 * Convierte la hora recibida/almacenada en MariaDB a HH:mm.
 * MariaDB puede devolver TIME como HH:mm:ss.
 */
function normalizeTime(value) {
    if (value === null || value === undefined || value === '') return null;
    return String(value).slice(0, 5);
}

function normalizeSchedules(schedules = []) {
    return schedules.map((schedule, index) => ({
        day: String(schedule.day),
        startTime: normalizeTime(schedule.startTime),
        endTime: normalizeTime(schedule.endTime),
        position: index,
    }));
}

async function insertSchedules(connection, className, schedules = []) {
    const normalized = normalizeSchedules(schedules);
    if (normalized.length === 0) return;

    const values = normalized.map((schedule) => [
        className,
        schedule.day,
        schedule.startTime,
        schedule.endTime,
        schedule.position,
    ]);

    await connection.query(
        `INSERT INTO ma_class_schedules
            (class_name, day, start_time, end_time, schedule_order)
         VALUES ?`,
        [values],
    );
}

/**
 * Crea una clase, incluidos sus datos y horarios, dentro de una transacción.
 * imageBlob debe ser Buffer o null.
 * @param {{className: string, pictogramId?: string, classroom?: string, teacher?: string, imageBlob?: Buffer|null, schedules?: Array}} classData
 * @returns {Promise<boolean>} false cuando ya existe una clase con ese nombre.
 */
export async function createClass(classData) {
    const {
        className,
        pictogramId = 'class',
        classroom = '',
        teacher = '',
        imageBlob = null,
        schedules = [],
    } = classData;

    const connection = await getDbPool().getConnection();
    try {
        await connection.beginTransaction();
        await connection.execute(
            `INSERT INTO ma_classes
                (class_name, pictogram_id, classroom, teacher, image_blob)
             VALUES (?, ?, ?, ?, ?)`,
            [className, pictogramId, classroom, teacher, imageBlob],
        );
        await insertSchedules(connection, className, schedules);
        await connection.commit();
        return true;
    } catch (error) {
        await connection.rollback();
        if (error?.code === 'ER_DUP_ENTRY') return false;
        throw error;
    } finally {
        connection.release();
    }
}

function convertClassRow(row, schedulesByClass) {
    const imageBinary = row.image_blob
        ? Buffer.from(row.image_blob).toString('base64')
        : null;

    return {
        id: row.class_name,
        className: row.class_name,
        name: row.class_name,
        pictogramId: row.pictogram_id,
        classroom: row.classroom ?? '',
        teacher: row.teacher ?? '',
        imageBinary,
        memberCount: Number(row.member_count ?? 0),
        schedules: schedulesByClass.get(row.class_name) ?? [],
    };
}

/**
 * Obtiene una página de clases y sus horarios desde MariaDB.
 * @param {number} pageNumber
 * @param {number} pageSize
 */
export async function getClassesList(pageNumber, pageSize) {
    pageNumber = Math.max(1, Math.round(Number(pageNumber) || 1));
    pageSize = Math.max(1, Math.min(128, Math.round(Number(pageSize) || 16)));
    const offset = pageSize * (pageNumber - 1);

    const [rows] = await getDbPool().query(
        `SELECT
            c.class_name,
            c.pictogram_id,
            c.classroom,
            c.teacher,
            (SELECT COUNT(member_id)
               FROM ma_class_members m
              WHERE m.class_name = c.class_name) AS member_count
         FROM ma_classes c
         ORDER BY c.class_name
         LIMIT ? OFFSET ?`,
        [pageSize, offset],
    );

    const schedulesByClass = new Map();
    if (rows.length > 0) {
        const classNames = rows.map((row) => row.class_name);
        const [scheduleRows] = await getDbPool().query(
            `SELECT class_name, day, start_time, end_time
               FROM ma_class_schedules
              WHERE class_name IN (?)
              ORDER BY class_name, schedule_order, schedule_id`,
            [classNames],
        );

        for (const row of scheduleRows) {
            if (!schedulesByClass.has(row.class_name)) {
                schedulesByClass.set(row.class_name, []);
            }
            schedulesByClass.get(row.class_name).push({
                day: row.day,
                startTime: normalizeTime(row.start_time),
                endTime: normalizeTime(row.end_time),
            });
        }
    }

    return rows.map((row) => convertClassRow(row, schedulesByClass));
}

/** Obtiene todos los datos de una clase concreta, incluida su imagen. */
export async function getClassByName(className) {
    const [rows] = await getDbPool().execute(
        `SELECT
            c.class_name,
            c.pictogram_id,
            c.classroom,
            c.teacher,
            c.image_blob,
            (SELECT COUNT(member_id)
               FROM ma_class_members m
              WHERE m.class_name = c.class_name) AS member_count
         FROM ma_classes c
         WHERE c.class_name = ?`,
        [className],
    );
    if (rows.length === 0) return null;

    const [scheduleRows] = await getDbPool().execute(
        `SELECT day, start_time, end_time
           FROM ma_class_schedules
          WHERE class_name = ?
          ORDER BY schedule_order, schedule_id`,
        [className],
    );
    const schedulesByClass = new Map([[className, scheduleRows.map((row) => ({
        day: row.day,
        startTime: normalizeTime(row.start_time),
        endTime: normalizeTime(row.end_time),
    }))]]);
    return convertClassRow(rows[0], schedulesByClass);
}

export async function getClassCount() {
    const [rows] = await getDbPool().query(
        `SELECT COUNT(*) AS count FROM ma_classes`,
    );
    return Number(rows[0]?.count ?? 0);
}

/**
 * Actualiza una clase y sustituye sus horarios. Si cambia el nombre, copia
 * también los miembros asignados antes de eliminar el nombre anterior.
 * Si imageBlob es undefined, conserva la imagen actual; si es null, la borra.
 * @returns {Promise<boolean|'duplicate'|'not-found'>}
 */
export async function updateClass(oldClassName, classData) {
    const {
        className: newClassName = oldClassName,
        pictogramId,
        classroom = '',
        teacher = '',
        schedules = [],
        imageBlob,
    } = classData;

    const connection = await getDbPool().getConnection();
    try {
        await connection.beginTransaction();

        const [existingRows] = await connection.execute(
            `SELECT pictogram_id, image_blob
               FROM ma_classes
              WHERE class_name = ?
              FOR UPDATE`,
            [oldClassName],
        );
        if (existingRows.length === 0) {
            await connection.rollback();
            return 'not-found';
        }

        const existing = existingRows[0];
        const finalPictogramId = pictogramId ?? existing.pictogram_id;
        const finalImageBlob = imageBlob === undefined ? existing.image_blob : imageBlob;

        if (newClassName !== oldClassName) {
            await connection.execute(
                `INSERT INTO ma_classes
                    (class_name, pictogram_id, classroom, teacher, image_blob)
                 VALUES (?, ?, ?, ?, ?)`,
                [newClassName, finalPictogramId, classroom, teacher, finalImageBlob],
            );

            // Conserva las asignaciones de alumnos/profesionales a la clase renombrada.
            await connection.execute(
                `INSERT IGNORE INTO ma_class_members (member_id, class_name)
                 SELECT member_id, ?
                   FROM ma_class_members
                  WHERE class_name = ?`,
                [newClassName, oldClassName],
            );
            await insertSchedules(connection, newClassName, schedules);

            await connection.execute(
                `DELETE FROM ma_class_members WHERE class_name = ?`,
                [oldClassName],
            );
            await connection.execute(
                `DELETE FROM ma_classes WHERE class_name = ?`,
                [oldClassName],
            );
        } else {
            await connection.execute(
                `UPDATE ma_classes
                    SET pictogram_id = ?, classroom = ?, teacher = ?, image_blob = ?
                  WHERE class_name = ?`,
                [finalPictogramId, classroom, teacher, finalImageBlob, oldClassName],
            );
            await connection.execute(
                `DELETE FROM ma_class_schedules WHERE class_name = ?`,
                [oldClassName],
            );
            await insertSchedules(connection, oldClassName, schedules);
        }

        await connection.commit();
        return true;
    } catch (error) {
        await connection.rollback();
        if (error?.code === 'ER_DUP_ENTRY') return 'duplicate';
        throw error;
    } finally {
        connection.release();
    }
}

/** Compatibilidad con el endpoint antiguo que solo cambiaba el pictograma. */
export async function setClassPictogram(className, pictogramId) {
    const [result] = await getDbPool().execute(
        `UPDATE ma_classes SET pictogram_id = ? WHERE class_name = ?`,
        [pictogramId, className],
    );
    return result.affectedRows > 0;
}

export async function getClassMemberList(className) {
    const [rows] = await getDbPool().query(
        `SELECT member_id FROM ma_class_members WHERE class_name = ?`,
        [className],
    );
    return rows.map((row) => row.member_id);
}

export async function addClassMember(className, userId) {
    const userRole = await getUserRole(userId);
    if (userRole !== UserRole.STUDENT && userRole !== UserRole.PROFESSIONAL) {
        return 'invalid';
    }
    const [result] = await getDbPool().execute(
        `INSERT IGNORE INTO ma_class_members (class_name, member_id) VALUES (?, ?)`,
        [className, userId],
    );
    return result.affectedRows > 0;
}

export async function removeClassMember(className, userId) {
    const [result] = await getDbPool().execute(
        `DELETE FROM ma_class_members WHERE class_name = ? AND member_id = ?`,
        [className, userId],
    );
    return result.affectedRows > 0;
}

export async function removeClass(className) {
    const connection = await getDbPool().getConnection();
    try {
        await connection.beginTransaction();
        await connection.execute(
            `DELETE FROM ma_class_members WHERE class_name = ?`,
            [className],
        );
        const [result] = await connection.execute(
            `DELETE FROM ma_classes WHERE class_name = ?`,
            [className],
        );
        await connection.commit();
        return result.affectedRows > 0;
    } catch (error) {
        await connection.rollback();
        throw error;
    } finally {
        connection.release();
    }
}
