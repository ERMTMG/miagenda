import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { UserCreationData } from "../routes/admin/user_management.js";
import crypto from 'node:crypto';

/**
 * @returns {[string, string]}
 */
function getDefaultPassHashAndSalt() {
    const SALT_LENGTH = 8;
    const salt = crypto.randomBytes(SALT_LENGTH).toString('hex');
    const DEFAULT_PASSWORD = 'password';
    const hashBuffer = crypto.argon2Sync('argon2id', {
        message: DEFAULT_PASSWORD,
        nonce: salt,
        parallelism: 1,
        memory: 2 ** 16,
        passes: 2,
        tagLength: 32,
    });
    return [hashBuffer.toString('hex'), salt];
}

/**
 * 
 * @param {string} username 
 * @param {Buffer?} imgBlob 
 * @returns {Promise<number>}
 */
async function createGenericUser(username, imgBlob) {
    const QUERY = `INSERT INTO ma_users (user_name, pass_hash, pass_salt, user_img, usable) 
    VALUES (?, ?, ?, ?, 1)`;
    const [passHash, passSalt] = getDefaultPassHashAndSalt();
    const [result] = await getDbPool().execute(QUERY, [username, passHash, passSalt, imgBlob]);
    return result.insertId;
}

/**
 * 
 * @param {number} userId 
 * @param {boolean} autonomyPermission 
 * @param {string[]} dietaryRestrictions 
 */
async function setStudentData(userId, autonomyPermission, dietaryRestrictions) {
    const STUDENT_AUTONOMY_QUERY = `INSERT INTO ma_students (user_id, autonomy_permission) VALUES (?, ?)`;
    const DIETARY_RESTRICTION_ADD_QUERY = `INSERT IGNORE INTO ma_dietary_restrictions (restriction_name) VALUES (?)`;
    const DIETARY_RESTRICTION_ASSIGN_QUERY = `INSERT INTO ma_student_diets (student_id, student_restriction) VALUES (?, ?)`;
    await getDbPool().execute(STUDENT_AUTONOMY_QUERY, [userId, autonomyPermission]);
    for(const restriction of dietaryRestrictions) {
        await getDbPool().execute(DIETARY_RESTRICTION_ADD_QUERY, [restriction]);
        await getDbPool().execute(DIETARY_RESTRICTION_ASSIGN_QUERY, [userId, restriction]);
    }
}  

/**
 * 
 * @param {number} userId 
 * @param {number[]} managedStudents 
 * @param {'professional' | 'family-tutor'} role 
 */
async function setProfessionalOrTutorData(userId, managedStudents, role) {
    const PROFESSIONAL_QUERY = `INSERT INTO ma_professional_management (prof_id, managed_student_id) VALUES ?`;
    const TUTOR_QUERY = `INSERT INTO ma_tutor_management (tutor_id, managed_student_id) VALUES ?`;
    const insertedValues = managedStudents.map(
        /** @returns {[number, number]} */ (studentId) => { return [userId, studentId]; }
    );
    if(role === 'professional') {
        await getDbPool().execute(PROFESSIONAL_QUERY, [insertedValues]);
    } else {
        await getDbPool().execute(TUTOR_QUERY, [insertedValues]);
    }
}

/**
 * @param {UserCreationData} userData
 * @returns {Promise<number>}
 */
export async function createNewUser(userData) {
    const { username, userImgBlob: imgBlobEncoded, userRole } = userData; 
    const imgBlob = (imgBlobEncoded === null) ? null : Buffer.from(imgBlobEncoded, 'base64');
    const userId = await createGenericUser(username, imgBlob);
    switch(userRole) {
      case 'student': {
        const autonomyPermission = (userData.autonomyPermission === undefined) ? true : userData.autonomyPermission;
        const dietaryRestrictions = (userData.dietaryRestrictions === undefined) ? [] : userData.dietaryRestrictions;
        await setStudentData(userId, autonomyPermission, dietaryRestrictions);
      } break;
      case 'professional':
      case 'family-tutor': {
        const managedStudents = (userData.monitoredStudentId === undefined) ? [] : userData.monitoredStudentId;
        await setProfessionalOrTutorData(userId, managedStudents, userRole);
      } break;
    }
    return userId;
}

/**
 * @param {{
 *      user_id: number
 *      user_name: string | undefined,
 *      user_img: any | undefined,
 *      usable: boolean | undefined,
 *      user_role: 'administrator' | 'professional' | 'family-tutor' | 'student' | undefined
 * }} row 
 * 
 * @typedef {{
 *      id: number
 *      name: string,
 *      imageBinary: string,
 *      usable: boolean,
 *      role: 'administrator' | 'professional' | 'family-tutor' | 'student'
 * }} UserRow
 * @returns {UserRow}
 */
function convertUserRow(row) {
    return {
        id: row.user_id,
        name: row.user_name || '',
        imageBinary: (Buffer.from(row.user_img || [])).toString('binary'),
        usable: row.usable || false,
        role: row.user_role || UserRole.STUDENT,
    }
}

/**
 * 
 * @param {number} userId 
 * @returns {Promise<UserRole?>}
 */
export async function getUserRole(userId) {
    const QUERY = 
    `SELECT 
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
    WHERE u.user_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [userId]);
    if(rows.length === 0) {
        return null;
    } else {
        /** @type {'administrator' | 'professional' | 'family-tutor' | 'student'} */
        const roleStr = rows[0].user_role;
        switch(roleStr) {
            case "administrator": return UserRole.ADMINISTRATOR;
            case "professional": return UserRole.PROFESSIONAL;
            case "family-tutor": return UserRole.FAMILY_TUTOR;
            case "student": return UserRole.STUDENT;
        }
    }
}

/**
 * Función implementativa de GET /api/admin/users
 * @param {number} pageNumber
 * @param {number} pageSize
 * @pre `pageNumber` y `pageSize` son números enteros.
 */
export async function getUserList(pageNumber, pageSize) {
    const offset = pageSize * (pageNumber - 1);

    const QUERY = 
    `SELECT 
        u.user_id,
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
    LIMIT ? OFFSET ?;`;

    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [pageSize, offset]);
    return rows.map(convertUserRow);
}

/**
 * @returns {Promise<number>}
 */
export async function getUserCount() {
    const QUERY = `SELECT COUNT(*) AS count FROM ma_users;`
    const [rows, _] = await getDbPool().query(QUERY);
    return rows[0].count;
}

/**
 * @param {number} userId
 * @returns {Promise<boolean>}
 */
export async function deleteUser(userId) {
    const QUERY = `UPDATE ma_users SET usable = 0 WHERE user_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [userId]);
    return result.affectedRows > 0;
}

/**
 * @param {number} userId
 *  * @typedef {{
 *      name: string,
 *      imageBinary: string,
 *      usable: boolean,
 *      role: 'administrator' | 'professional' | 'family-tutor' | 'student',
 *      other: undefined
 * }} UserRow
 * @returns {UserRow}
 */
export async function getUserById(userId) {
}

/**
 * @param {number} tutorId 
 * @param {number} managedStudentId 
 * @returns {Promise<boolean | 'invalid-tutor' | 'invalid-student'>}
 */
export async function addManagedStudentToTutor(tutorId, managedStudentId) {
    const tutorRoleCheck = await getUserRole(tutorId);
    console.log(`tutor role: ${tutorRoleCheck}`);
    if(tutorRoleCheck !== UserRole.PROFESSIONAL && tutorRoleCheck !== UserRole.FAMILY_TUTOR) {
        return 'invalid-tutor';
    }
    const studentRoleCheck = await getUserRole(managedStudentId);
    console.log(`student role: ${studentRoleCheck}`);
    if(studentRoleCheck !== UserRole.STUDENT) {
        return 'invalid-student';
    }

    const PROFESSIONAL_QUERY = `INSERT IGNORE INTO ma_professional_management (prof_id, managed_student_id) VALUES (?, ?);`;
    const TUTOR_QUERY = `INSERT IGNORE INTO ma_tutor_management (tutor_id, managed_student_id) VALUES (?, ?);`;
    const query = (tutorRoleCheck === UserRole.PROFESSIONAL) ? PROFESSIONAL_QUERY : TUTOR_QUERY;

    const [result, _] = await getDbPool().execute(query, [tutorId, managedStudentId]);
    return (result.affectedRows > 0);
}

/**
 * 
 * @param {number} tutorId 
 * @param {number} managedStudentId 
 */
export async function removeManagedStudentFromTutor(tutorId, managedStudentId) {
    const tutorRoleCheck = await getUserRole(tutorId);
    if(tutorRoleCheck !== UserRole.PROFESSIONAL && tutorRoleCheck !== UserRole.FAMILY_TUTOR) {
        return 'invalid-tutor';
    }
    const studentRoleCheck = await getUserRole(managedStudentId);
    if(studentRoleCheck !== UserRole.STUDENT) {
        return 'invalid-student';
    }

    const PROFESSIONAL_QUERY = `DELETE FROM ma_professional_management WHERE prof_id = ? AND managed_student_id = ?;`;
    const TUTOR_QUERY = `DELETE FROM ma_tutor_management WHERE tutor_id = ? AND managed_student_id = ?;`;
    const query = (tutorRoleCheck === UserRole.PROFESSIONAL) ? PROFESSIONAL_QUERY : TUTOR_QUERY;

    const [result, _] = await getDbPool().execute(query, [tutorId, managedStudentId]);
    return (result.affectedRows > 0);
}