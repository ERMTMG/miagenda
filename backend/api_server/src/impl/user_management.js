import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";

// TODO: diseñar api
/**
 * @param  {...any} _
 */
export async function createNewUser(..._) {

}

/**
 * @param {{
 *      user_name: string | undefined,
 *      user_img: any | undefined,
 *      usable: boolean | undefined,
 *      user_role: 'administrator' | 'professional' | 'family-tutor' | 'student' | undefined
 * }} row 
 * 
 * @typedef {{
 *      name: string,
 *      imageBinary: string,
 *      usable: boolean,
 *      role: 'administrator' | 'professional' | 'family-tutor' | 'student'
 * }} UserRow
 * @returns {UserRow}
 */
function convertUserRow(row) {
    return {
        name: row.user_name || '',
        imageBinary: (Buffer.from(row.user_img) || Buffer.from([])).toString('binary'),
        usable: row.usable || false,
        role: row.user_role || UserRole.STUDENT,
    }
}

/**
 * Función implementativa de GET /api/admin/users
 * @param {number} pageNumber
 * @param {number} pageSize
 * @pre `pageNumber` y `pageSize` son números enteros.
 */
export async function getUserList(pageNumber, pageSize) {
    const MAX_PAGE_SIZE = 128;

    pageNumber = Math.round(pageNumber);
    pageSize = Math.round(pageSize);

    const offset = pageSize * (pageNumber - 1);

    const QUERY = 
    `SELECT 
        u.user_name, 
        u.user_img, 
        u.usable, 
        CASE
            WHEN a.user_id IS NOT NULL THEN 'administrator'
            WHEN p.user_id IS NOT NULL THEN 'professional'
            WHEN f.user_id IS NOT NULL THEN 'family-tutor'
            WHEN s.user_id IS NOT NULL THEN 'student'
            ELSE '--'
        END AS 'user_role'
    FROM ma_users u
    LEFT JOIN ma_admins a ON a.user_id = u.user_id
    LEFT JOIN ma_professionals p ON p.user_id = u.user_id
    LEFT JOIN ma_family_tutors f ON f.user_id = u.user_id
    LEFT JOIN ma_students s on s.user_id = u.user_id
    ORDER BY u.user_id
    LIMIT :limit OFFSET :offset;`;

    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, { limit: pageSize, offset });
    return rows.map(convertUserRow);
}

/**
 * @returns {number}
 */
export async function getUserCount() {
    const QUERY = `SELECT COUNT(*) AS count FROM ma_users;`
    const [rows, _] = await getDbPool().query(QUERY);
    return rows[0].count;
}