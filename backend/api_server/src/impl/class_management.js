import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { getUserRole } from "./user_management.js";

/**
 * Crea una clase nueva en la base de datos.
 * @param {string} className 
 * @param {string} pictogramId Identificador del pictograma correspondiente a la clase en la API de ARASAAC
 * @returns {Promise<boolean>} Devuelve `false` si ya existe una clase con el nombre `className`.
 */
export async function createClass(className, pictogramId) {
    const QUERY = `INSERT INTO ma_classes (class_name, pictogram_id) VALUES (?, ?)`;
    try {
        const [result, _] = await getDbPool().execute(QUERY, [className, pictogramId]);
        return (result.affectedRows > 0); // No sé en qué mundo no sería true, pero por si acaso
    } catch(err) { // Si hay error, podemos asumir que es porque la clave primaria (el nombre de clase) está repetida
        return false;
    }
}

/**
 * Transforma una fila de salida de la base de datos correspondiente a una clase a formato JSON estándar.
 * @param {{
 *  class_name: string,
 *  pictogram_id: string,
 *  member_count: number
 * }} row 
 * @typedef {{
 *  className: string,
 *  pictogramId: string,
 *  memberCount: number
 * }} ClassRow
 * @returns {ClassRow}
 */
function convertClassRow(row) {
    return { className: row.class_name, pictogramId: row.pictogram_id, memberCount: row.member_count };
}

/**
 * Obtiene una página de la lista de todas las clases, ordenadas por número de miembros.
 * TODO: a lo mejor añadir una opción para ordenar por otros criterios
 * @param {number} pageNumber 
 * @param {number} pageSize 
 * @returns Un _array_ de las clases correspondientes a dicha página.
 * @pre `pageNumber` y `pageSize` son números enteros.
 */
export async function getClassesList(pageNumber, pageSize) {
    pageNumber = Math.round(pageNumber);
    pageSize = Math.round(pageSize);

    const offset = pageSize * (pageNumber - 1);

    const QUERY = `SELECT 
        c.class_name, 
        c.pictogram_id, 
        (SELECT COUNT(member_id) FROM ma_class_members m WHERE m.class_name = c.class_name) member_count
    FROM ma_classes c
    ORDER BY member_count
    LIMIT ? OFFSET ?;
    `;
    /** @type {[object[], _]} */
    const [rows, _] = await getDbPool().query(QUERY, [pageSize, offset]);
    return rows.map(convertClassRow);
}

/**
 * Devuelve el número total de clases que existen en el sistema.
 * @returns {Promise<number>}
 */
export async function getClassCount() {
    const QUERY = `SELECT COUNT(*) as count FROM ma_classes;`
    const [rows, _] = await getDbPool().query(QUERY);
    return rows[0].count;
}

/**
 * Modifica los datos de la clase cuyo nombre sea `className`, cambiando su identificador de pictograma por el especificado.
 * @param {string} className 
 * @param {string} pictogramId 
 * @returns {Promise<boolean>} Devuelve `true` solo si la clase con dicho nombre ya existía
 */
export async function setClassPictogram(className, pictogramId) {
    const QUERY = `UPDATE ma_classes SET pictogram_id = ? WHERE class_name = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [pictogramId, className]);
    return (result.affectedRows > 0);
}

/**
 * Obtiene la lista de los identificadores de todos los miembros de una clase. Devuelve la lista vacía si la clase no existe.
 * @param {string} className 
 * @returns {Promise<number[]>}
 */
export async function getClassMemberList(className) {
    const QUERY = `SELECT m.member_id FROM ma_class_members m WHERE m.class_name = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [className]);
    return rows.map((row) => { return row.member_id; });
}

/**
 * Añade un miembro nuevo a una clase.
 * @param {string} className 
 * @param {number} userId 
 * @returns {Promise<boolean | 'invalid'>} Devuelve `'invalid'` si el ID del usuario no es válido (tiene que ser estudiante o profesional). Si es válido, devuelve `true` solo cuando la clase en cuestión ya existía y no tenía al usuario dado como miembro.
 */
export async function addClassMember(className, userId) {
    const userRole = await getUserRole(userId);
    if(userRole !== UserRole.STUDENT & userRole !== UserRole.PROFESSIONAL) {
        return 'invalid';
    }
    const QUERY = `INSERT IGNORE INTO ma_class_members (class_name, member_id) VALUES (?, ?);`;
    const [result, _] = await getDbPool().query(QUERY, [className, userId]);
    return (result.affectedRows > 0);
}

/**
 * Elimina un miembro de una clase.
 * @param {string} className 
 * @param {number} userId 
 * @returns Devuelve `true` solo si el miembro y la clase existían y el miembro ya estaba en la clase.
 */
export async function removeClassMember(className, userId) {
    const QUERY = `DELETE FROM ma_class_members WHERE class_name = ? AND member_id = ?;`
    const [result, _] = await getDbPool().query(QUERY, [className, userId]);
    return (result.affectedRows > 0);
}

/**
 * Hace la función auxiliar de eliminar todos los miembros apuntados a una clase antes de borrarla.
 * @param {string} className 
 */
async function clearClass(className) {
    const QUERY = `DELETE FROM ma_class_members WHERE class_name = ?;`;

    const _ = await getDbPool().execute(QUERY, [className]);
}

/**
 * Elimina una clase del sistema junto con todos sus miembros apuntados.
 * @param {string} className 
 * @returns {Promise<boolean>} Devuelve `false` si la clase no existía
 */
export async function removeClass(className) {
    const QUERY = `DELETE FROM ma_classes WHERE class_name = ?;`;

    await clearClass(className);

    const [result, _] = await getDbPool().execute(QUERY, [className]);
    return (result.affectedRows > 0);
}