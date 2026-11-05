import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { getUserRole } from "./user_management.js";

/**
 * 
 * @param {string} className 
 * @param {string} pictogramId 
 * @returns {Promise<boolean>}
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
 * 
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
 * 
 * @param {number} pageNumber 
 * @param {number} pageSize 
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
 * 
 * @returns {Promise<number>}
 */
export async function getClassCount() {
    const QUERY = `SELECT COUNT(*) as count FROM ma_classes;`
    const [rows, _] = await getDbPool().query(QUERY);
    return rows[0].count;
}

/**
 * 
 * @param {string} className 
 * @param {string} pictogramId 
 * @returns {Promise<boolean>}
 */
export async function setClassPictogram(className, pictogramId) {
    const QUERY = `UPDATE ma_classes SET pictogram_id = ? WHERE class_name = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [pictogramId, className]);
    return (result.affectedRows > 0);
}

/**
 * @param {string} className 
 * @returns {Promise<number[]>}
 */
export async function getClassMemberList(className) {
    const QUERY = `SELECT m.member_id FROM ma_class_members m WHERE m.class_name = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [className]);
    return rows.map((row) => { return row.member_id; });
}

/**
 * 
 * @param {string} className 
 * @param {number} userId 
 * @returns {Promise<boolean | 'invalid'>}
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
 * 
 * @param {string} className 
 * @param {number} userId 
 */
export async function removeClassMember(className, userId) {
    const QUERY = `DELETE FROM ma_class_members WHERE class_name = ? AND member_id = ?;`
    const [result, _] = await getDbPool().query(QUERY, [className, userId]);
    return (result.affectedRows > 0);
}