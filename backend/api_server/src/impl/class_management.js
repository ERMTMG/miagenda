import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { ClassFilterMode, ClassOrderMode } from "../routes/admin/class_management.js";
import { getUserRole } from "./user_management.js";

/**
 * Crea una clase nueva en la base de datos.
 * @param {string} className 
 * @param {string} pictogramId Identificador del pictograma correspondiente a la clase en la API de ARASAAC
 * @param {string?} classGrade 
 * @returns {Promise<number>} Devuelve el identificador de la clase creada.
 */
export async function createClass(className, pictogramId, classGrade) {
    const QUERY = `INSERT INTO ma_classes (class_name, pictogram_id, class_grade) VALUES (?, ?, ?)`;
    const [result, _] = await getDbPool().execute(QUERY, [className, pictogramId, classGrade]);
    return result.insertId;
}

/**
 * Transforma una fila de salida de la base de datos correspondiente a una clase a formato JSON estándar.
 * @typedef {{
 *  id: number,
 *  className: string,
 *  pictogramId: string,
 *  classGrade?: string,
 *  memberCount: number
 * }} ClassRow
 * @param {{
 *  class_id: number,
 *  class_name: string,
 *  pictogram_id: string,
 *  class_grade: string?,
 *  member_count: number,
 * }} row 
 * @returns {ClassRow}
 */
function convertClassRow(row) {
    return { 
        id: row.class_id,
        className: row.class_name, 
        pictogramId: row.pictogram_id, 
        classGrade: (row.class_grade !== null ? row.class_grade : undefined), 
        memberCount: row.member_count 
    };
}


/**
 * Genera la parte del _query_ que gestiona el criterio de ordenación a partir del modo de ordenación dado.
 * @param {ClassOrderMode} order 
 */
function getClassOrderCriterion(order) {
    switch(order) {
        case "name":    return 'class_name, class_id';
        case "grade":   return 'class_grade, class_id';
        default:        return 'member_count, class_id';
    }
}

/**
 * Genera la parte del _query_ que gestiona el criterio de filtro a partir del modo de filtro dado.
 * @param {ClassFilterMode} filter 
 */
function getClassFilterCondition(filter) {
    switch(filter) {
        case "name":    return 'LOWER(class_name) LIKE LOWER(CONCAT(\'%\', ?, \'%\'))';
        case "grade":   return 'LOWER(class_grade) LIKE LOWER(CONCAT(\'%\', ?, \'%\'))';
        default:        return '1';
    }
}

/**
 * Obtiene una página de la lista de todas las clases
 * @param {number} pageNumber 
 * @param {number} pageSize 
 * @param {ClassOrderMode} order El modo de ordenación, véase la definición del tipo
 * @param {ClassFilterMode} filter El modo de filtro, 〃
 * @param {string | undefined} filterTerm Término auxiliar de búsqueda para el filtro
 * @returns Un _array_ de las clases correspondientes a dicha página.
 * @pre `pageNumber` y `pageSize` son números enteros.
 */
export async function getClassesList(pageNumber, pageSize, order, filter, filterTerm) {
    const offset = pageSize * (pageNumber - 1);
    const orderCriterion = getClassOrderCriterion(order);
    const filterCondition = getClassFilterCondition(filter);

    const QUERY = `SELECT 
        c.class_id,
        c.class_name, 
        c.pictogram_id, 
        c.class_grade,
        (
            SELECT COUNT(m.member_id)
            FROM ma_class_members m
            INNER JOIN ma_students s ON s.user_id = m.member_id
            INNER JOIN ma_users u ON u.user_id = m.member_id
            WHERE m.class_id = c.class_id
              AND u.usable = TRUE
        ) AS member_count
    FROM ma_classes c
    WHERE ${filterCondition}
    ORDER BY ${orderCriterion}
    LIMIT ? OFFSET ?;
    `;
    /** @type {any[]} */ const preparedValues = [pageSize, offset];
    if(filter !== 'none') {
        preparedValues.splice(0, 0, filterTerm !== undefined ? filterTerm : '');
    }
    /** @type {[object[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, preparedValues);
    return rows.map(convertClassRow);
}

/**
 * Devuelve el número total de clases que existen en el sistema.
 * @param {ClassFilterMode} filter 
 * @param {string | undefined} filterTerm 
 * @returns {Promise<number>}
 */
export async function getClassCount(filter, filterTerm) {
    const filterCondition = getClassFilterCondition(filter);
    const QUERY = `SELECT COUNT(*) as count FROM ma_classes WHERE ${filterCondition};`
    /** @type {Array<{count: number}>} */ let rows;
    if(filter !== 'none') {
        [rows] = await getDbPool().query(QUERY, [(filterTerm !== undefined ? filterTerm : '')]);
    } else {
        [rows] = await getDbPool().query(QUERY);
    }
    return rows[0].count;
}

/**
 * Devuelve información sobre todas las clases en las que un usuario está
 * @param {number} userId 
 */
export async function getClassesOfUser(userId) {
    const QUERY = `SELECT 
        c.class_id,
        c.class_name, 
        c.pictogram_id, 
        c.class_grade,
        (
            SELECT COUNT(m.member_id)
            FROM ma_class_members m
            INNER JOIN ma_students s ON s.user_id = m.member_id
            WHERE m.class_id = c.class_id
        ) member_count
        FROM ma_classes c
        INNER JOIN ma_class_members m ON c.class_id = m.class_id
        WHERE m.member_id = ?;
    `;
    /** @type {[object[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, [userId]);
    return rows.map(convertClassRow);
}

/**
 * Modifica los datos de la clase con el identificador dado
 * @param {number} classId
 * @param {string | undefined} className 
 * @param {string | undefined} pictogramId 
 * @param {string | null | undefined} classGrade
 * @returns {Promise<boolean>} Devuelve `true` solo si la clase con dicho ID ya existía
 */
export async function setClassData(classId, className, pictogramId, classGrade) {
    const updateData = { 
        class_name: className,
        pictogram_id: pictogramId, 
        class_grade: classGrade 
    }
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    console.log(updatedFields);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_classes SET ${queryUpdatePart} WHERE class_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, classId]);
        return (result.affectedRows > 0);
    }
    return false;
}

/**
 * Obtiene la lista de los identificadores de todos los miembros de una clase. Devuelve la lista vacía si la clase no existe.
 * @param {number} classId 
 * @returns {Promise<number[]>}
 */
export async function getClassMemberList(classId) {
    const QUERY = `SELECT m.member_id FROM ma_class_members m WHERE m.class_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [classId]);
    return rows.map((row) => { return row.member_id; });
}

/**
 * Añade un miembro nuevo a una clase.
 * @param {number} classId 
 * @param {number} userId 
 * @returns {Promise<boolean | 'invalid'>} Devuelve `'invalid'` si el ID del usuario no es válido (tiene que ser estudiante o profesional). Si es válido, devuelve `true` solo cuando la clase en cuestión ya existía y no tenía al usuario dado como miembro.
 */
export async function addClassMember(classId, userId) {
    const userRole = await getUserRole(userId);
    if(userRole !== UserRole.STUDENT & userRole !== UserRole.PROFESSIONAL) {
        return 'invalid';
    }
    const QUERY = `INSERT IGNORE INTO ma_class_members (class_id, member_id) VALUES (?, ?);`;
    const [result, _] = await getDbPool().query(QUERY, [classId, userId]);
    return (result.affectedRows > 0);
}

/**
 * Elimina un miembro de una clase.
 * @param {classId} classId 
 * @param {number} userId 
 * @returns Devuelve `true` solo si el miembro y la clase existían y el miembro ya estaba en la clase.
 */
export async function removeClassMember(classId, userId) {
    const QUERY = `DELETE FROM ma_class_members WHERE class_id = ? AND member_id = ?;`
    const [result, _] = await getDbPool().query(QUERY, [classId, userId]);
    return (result.affectedRows > 0);
}

/**
 * Hace la función auxiliar de eliminar todos los miembros apuntados a una clase antes de borrarla.
 * @param {number} classId 
 */
async function clearClass(classId) {
    const QUERY = `DELETE FROM ma_class_members WHERE class_id = ?;`;

    const _ = await getDbPool().execute(QUERY, [classId]);
}

/**
 * Elimina una clase del sistema junto con todos sus miembros apuntados.
 * @param {number} classId 
 * @returns {Promise<boolean>} Devuelve `false` si la clase no existía
 */
export async function removeClass(classId) {
    const QUERY = `DELETE FROM ma_classes WHERE class_id = ?;`;

    await clearClass(classId);

    const [result, _] = await getDbPool().execute(QUERY, [classId]);
    return (result.affectedRows > 0);
}

/**
 * Obtiene el nombre de una clase a partir de su identificador.
 * @param {number} classId 
 * @returns {Promise<string | null>} Devuelve `null` si el identificador no corresponde a ninguna clase
 */
export async function getClassName(classId) {
    const QUERY = `SELECT class_name FROM ma_classes WHERE class_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [classId]);
    if(rows.length !== 1) {
        return null;
    } 
    return rows[0].class_name;
}

/**
 * Obtiene una lista en formato reducido de los estudiantes que pertenecen a una clase en específico, para el inicio de sesión accesible.
 * @param {number} classId 
 * @returns {Promise<Array<{
 *  id: number,
 *  imgBlob: string?,
 *  name: string
 * }>>}
 */
export async function getLoginStudentsFromClass(classId) {
    const QUERY = `SELECT
        c.member_id AS user_id,
        u.user_img,
        u.user_name
    FROM
        ma_class_members c
        INNER JOIN ma_students s ON s.user_id = c.member_id
        INNER JOIN ma_users u ON u.user_id = c.member_id
    WHERE u.usable = TRUE
        AND c.class_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [classId]);
    return rows.map((row) => {
        return {
            id: row.user_id,
            role: 'student',
            imgBlob: (row.user_img === null) ? null : row.user_img.toString('base64'),
            name: row.user_name
        };
    });
}

/**
 * Obtiene una lista en formato reducido de los estudiantes que no pertenecen a ninguna clase, para el inicio de sesión accesible.
 * @param {number} pageNumber 
 * @param {number} pageSize 
 */
export async function getLoginUngroupedStudents(pageNumber, pageSize) {
    const offset = (pageNumber - 1) * pageSize;
    const QUERY = `SELECT
        u.user_img,
        u.user_name
    FROM
        ma_students s
        LEFT JOIN ma_users u ON u.user_id = s.user_id
    WHERE u.usable = TRUE
        AND NOT EXISTS (
            SELECT 1 FROM ma_class_members c WHERE c.member_id = u.user_id
        );
    LIMIT ? OFFSET ?`;
    /** @type {[Array<object & { user_img: Buffer? }>, _]} */
    const [rows, _] = await getDbPool().query(QUERY, [pageSize, offset]);
    return rows.map((row) => {
        return {
            id: row.user_id,
            imgBlob: (row.user_img === null) ? null : row.user_img.toString('base64'),
            name: row.user_name
        };
    });
}