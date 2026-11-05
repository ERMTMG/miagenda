import { getDbPool } from "../db_pool.js";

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