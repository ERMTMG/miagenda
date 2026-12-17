import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { UserCreationData, UserOrderMode, UserFilterMode } from "../routes/admin/user_management.js";
import crypto, { getRandomValues } from 'node:crypto';
import { getClassesOfUser } from "./class_management.js";

/**
 * Crea una sal aleatoria, _hashea_ la contraseña por defecto junto a ella, y devuelve el _hash_ y la sal.
 * @returns {[string, string]} El primer elemento es el _hash_ y el segundo la sal.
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
 * Se encarga de hacer la inserción en la tabla genérica de usuarios, sin tener en cuenta el rol.
 * @param {string} username 
 * @param {Buffer?} imgBlob 
 * @returns {Promise<number>} Devuelve el identificador del usuario creado.
 */
async function createGenericUser(username, imgBlob) {
    const QUERY = `INSERT INTO ma_users (user_name, pass_hash, pass_salt, user_img, usable) 
    VALUES (?, ?, ?, ?, 1)`;
    const [passHash, passSalt] = getDefaultPassHashAndSalt();
    const [result] = await getDbPool().execute(QUERY, [username, passHash, passSalt, imgBlob]);
    return result.insertId;
}

/**
 * Declara un usuario en la BD como alumno, rellenando los datos específicos de su rol.
 * @param {number} userId 
 * @param {boolean} autonomyPermission 
 * @param {string[]} dietaryRestrictions 
 */
async function setStudentData(userId, autonomyPermission, dietaryRestrictions) {
    const STUDENT_AUTONOMY_QUERY = `INSERT INTO ma_students (user_id, autonomy_permission) VALUES (?, ?)`;
    const CONFIG_CREATION_QUERY = `INSERT INTO ma_student_config (student_id) VALUES (?);`;
    const DIETARY_RESTRICTION_ADD_QUERY = `INSERT IGNORE INTO ma_dietary_restrictions (restriction_name) VALUES (?)`;
    const DIETARY_RESTRICTION_ASSIGN_QUERY = `INSERT INTO ma_student_diets (student_id, student_restriction) VALUES (?, ?)`;
    await getDbPool().execute(STUDENT_AUTONOMY_QUERY, [userId, autonomyPermission]);
    await getDbPool().execute(CONFIG_CREATION_QUERY, [userId]);
    for(const restriction of dietaryRestrictions) {
        await getDbPool().execute(DIETARY_RESTRICTION_ADD_QUERY, [restriction]);
        await getDbPool().execute(DIETARY_RESTRICTION_ASSIGN_QUERY, [userId, restriction]);
    }
}  

/**
 * Declara un usuario en la BD como tutor (profesional ó tutor familiar), rellenando los datos específicos de su rol (ambos tienen los mismos datos específicos)
 * @param {number} userId 
 * @param {number[]} managedStudents 
 * @param {'professional' | 'family-tutor'} role 
 */
async function setProfessionalOrTutorData(userId, managedStudents, role) {
    // 1. Insertamos el usuario en su tabla de rol correspondiente para que getUserRole no devuelva '--'
    if (role === 'professional') {
        await getDbPool().execute(`INSERT INTO ma_professionals (user_id) VALUES (?)`, [userId]);
    } else {
        await getDbPool().execute(`INSERT INTO ma_family_tutors (user_id) VALUES (?)`, [userId]);
    }

    // 2. Si no le han asignado alumnos, cortamos la ejecución aquí
    if (!managedStudents || managedStudents.length === 0) {
        return;
    }

    // 3. Si hay alumnos, creamos las relaciones en la base de datos
    const PROFESSIONAL_QUERY = `INSERT INTO ma_professional_management (prof_id, managed_student_id) VALUES ?`;
    const TUTOR_QUERY = `INSERT INTO ma_tutor_management (tutor_id, managed_student_id) VALUES ?`;
    
    const insertedValues = managedStudents.map(
        (studentId) => [userId, studentId]
    );

    // Nota: Para inserciones múltiples (Bulk Insert) con arrays anidados en MySQL2, 
    // es mejor usar .query() en lugar de .execute()
    if(role === 'professional') {
        await getDbPool().query(PROFESSIONAL_QUERY, [insertedValues]);
    } else {
        await getDbPool().query(TUTOR_QUERY, [insertedValues]);
    }
}

/**
 * Crea un nuevo usuario y rellena todos sus detalles con los datos del JSON dado.
 * @param {UserCreationData} userData
 * @returns {Promise<number>} El identificador del usuario recién creado.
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
        const managedStudents = (userData.monitoredStudentIds === undefined) ? [] : userData.monitoredStudentIds;
        await setProfessionalOrTutorData(userId, managedStudents, userRole);
      } break;
    }
    return userId;
}

/**
 * Transforma una fila de salida de la base de datos correspondiente a un usuario a formato JSON estándar.
 * @param {{
 *      user_id: number
 *      user_name: string | undefined,
 *      user_img: any | undefined,
 *      usable: boolean | undefined,
 *      user_role: 'administrator' | 'professional' | 'family-tutor' | 'student' | undefined
 * }} row 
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
        imageBinary: row.user_img ? Buffer.from(row.user_img).toString('base64') : '',
        usable: row.usable || false,
        role: row.user_role || UserRole.STUDENT,
    }
}

/**
 * Obtiene el rol correspondiente a un identificador de usuario, devolviéndolo como miembro del enumerado `UserRole`.
 * @param {number} userId 
 * @returns {Promise<UserRole?>} Devuelve `null` si el usuario con dicho ID no existe.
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
 * Genera la parte del _query_ que gestiona el criterio de ordenación a partir del modo de ordenación dado.
 * @param {UserOrderMode} order 
 */
function getUserOrderCriterion(order) {
    switch(order) {
        case "username":    return 'user_name, user_id'; 
        case "role":        return 'user_role, user_id';
        case "default":     return 'user_id';
    }
}

/**
 * Genera la parte del _query_ que gestiona el criterio de filtro a partir del modo de filtro dado, para la consulta general de usuarios.
 * @param {UserFilterMode} filter 
 */
function getUserFilterCondition(filter) {
    switch(filter) {
        case "usable":          return 'usable = 1';
        case "notusable":       return 'usable = 0';
        case "student":         return 'user_role = \'student\''; 
        case "professional":    return 'user_role = \'professional\''; 
        case "family-tutor":    return 'user_role = \'family-tutor\''; 
        case "administrator":   return 'user_role = \'administrator\''; 
        case "name":            return 'LOWER(user_name) LIKE LOWER(CONCAT(\'%\', ?, \'%\'))';
        default:                return '1';
    }
}

/**
 * Genera el _query_ que obtiene el número de usuarios a partir del criterio de filtro dado.
 * @param {UserFilterMode} filter 
 */
function getCountQueryByFilterCondition(filter) {
    switch(filter) {
        case "none":            return `SELECT COUNT(*) AS count FROM ma_users;`;
        case "usable":          return `SELECT COUNT(*) AS count FROM ma_users WHERE usable = 1;`;
        case "notusable":       return `SELECT COUNT(*) AS count FROM ma_users WHERE usable = 0;`;
        case "student":         return `SELECT COUNT(*) AS count FROM ma_students;`;
        case "professional":    return `SELECT COUNT(*) AS count FROM ma_professionals;`;
        case "family-tutor":    return `SELECT COUNT(*) AS count FROM ma_family_tutors;`;
        case "administrator":   return `SELECT COUNT(*) AS count FROM ma_admins;`;
        case "name":            return `SELECT COUNT(*) AS count FROM ma_users WHERE LOWER(user_name) LIKE LOWER(CONCAT(\'%\', ?, \'%\'));`;
    }
}

/**
 * Obtiene una página de la lista de todos los usuarios, ordenados por identificador.
 * @param {number} pageNumber
 * @param {number} pageSize
 * @param {UserOrderMode} order
 * @param {UserFilterMode} filter  
 * @param {string | undefined} filterTerm
 * @pre `pageNumber` y `pageSize` son números enteros.
 */
export async function getUserList(pageNumber, pageSize, order, filter, filterTerm) {
    const offset = pageSize * (pageNumber - 1);
    const orderCriterion = getUserOrderCriterion(order);
    const filterCondition = getUserFilterCondition(filter);

    const QUERY = 
    `WITH users AS (
        SELECT 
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
    ) SELECT * FROM users
    WHERE ${filterCondition}
    ORDER BY ${orderCriterion}
    LIMIT ? OFFSET ?;`;
    /** @type {any[]} */ const preparedValues = [pageSize, offset];
    if(filter === 'name') {
        preparedValues.splice(0, 0, filterTerm !== undefined ? filterTerm : '');
    }
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, preparedValues);
    return rows.map(convertUserRow);
}

/**
 * Obtiene una lista con información reducida de los usuarios para evitar tener que obtener todos los BLOBs.
 */
export async function getUserBasicList() {
    const QUERY = 
    `SELECT 
        u.user_id,
        u.user_name, 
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
    WHERE u.usable = TRUE;`;
    /** @type {[Array<{ user_id: number, user_name: string, user_role: 'administrator' | 'professional' | 'family-tutor' | 'student' }, _]>} */
    const [rows, _] = await getDbPool().query(QUERY);
    return rows.map(row => { return { id: row.user_id, username: row.user_name, userRole: row.user_role }; });
}

/**
 * Obtiene una lista con información reducida sobre los usuarios, solamente los nombres y las imágenes
 * @param {number} pageNumber 
 * @param {number} pageSize 
 * @returns {Promise<[Array<{id: number, name: string, imgBlob: string}>, number]>}
 */
export async function getUserImgsList(pageNumber, pageSize) {
    const QUERY = `SELECT
        s.user_id,
        u.user_name,
        u.user_img
    FROM ma_students s LEFT JOIN ma_users u ON u.user_id = s.user_id
    WHERE u.usable = TRUE
    ORDER BY s.user_id
    LIMIT ? OFFSET ?;
    `;
    const offset = (pageNumber - 1) * pageSize;
    /** @type {[Array<{ user_id: number, user_name: string, user_img: Buffer? }>, _]} */
    const [rows, _l] = await getDbPool().query(QUERY, [pageSize, offset]);
    const COUNT_QUERY = `SELECT COUNT(*) AS count FROM ma_students s LEFT JOIN ma_users u on u.user_id = s.user_id WHERE u.usable = TRUE;`;
    const [countRows, _c] = await getDbPool().query(COUNT_QUERY);
    const usersList = rows.map(row => { 
        return { 
            id: row.user_id, 
            name: row.user_name,
            imgBlob: (row.user_img === null ? null : row.user_img.toString('base64')) 
        }; 
    });
    /** @type {number} */ const count = countRows[0].count;
    return [usersList, count]
}

/**
 * Obtiene el número total de usuarios que existen en el sistema.
 * @param {UserFilterMode} filter 
 * @param {string | undefined} filterTerm 
 * @returns {Promise<number>}
 */
export async function getUserCount(filter, filterTerm) {
    const QUERY = getCountQueryByFilterCondition(filter);
    /** @type {Array<{count: number}>} */ let rows;
    if(filter === 'name') {
        [rows] = await getDbPool().query(QUERY, [(filterTerm !== undefined ? filterTerm : '')]);
    } else {
        [rows] = await getDbPool().query(QUERY);
    }
    return rows[0].count;
}

/**
 * Alterna el estado de un usuario: si está dado de alta (1) lo da de baja (0), y viceversa.
 * @param {number} userId
 * @returns {Promise<number | null>} Devuelve 1 (alta), 0 (baja), o null si falla.
 */
export async function deleteUser(userId) {
    const CHECK_QUERY = `SELECT usable FROM ma_users WHERE user_id = ?;`;
    const [rows, _] = await getDbPool().execute(CHECK_QUERY, [userId]);
    
    if (rows.length === 0) {
        return null; // El usuario no existe
    }
    
    const estadoActual = rows[0].usable;
    const nuevoEstado = estadoActual ? 0 : 1;
    
    const UPDATE_QUERY = `UPDATE ma_users SET usable = ? WHERE user_id = ?;`;
    const [result, __] = await getDbPool().execute(UPDATE_QUERY, [nuevoEstado, userId]);
    
    // Si se actualizó correctamente, devolvemos el nuevo estado
    return result.affectedRows > 0 ? nuevoEstado : null;
}

/**
 * Obtiene todos los detalles de un usuario a partir de su ID.
 * @param {number} userId
 * @returns {Promise<object | null>} Devuelve el objeto del usuario o null si no existe.
 */
export async function getUserById(userId) {
    // 1. Obtener los datos genéricos y el rol
    const USER_QUERY = `
    SELECT 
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
    WHERE u.user_id = ?;`;

    const [rows, _] = await getDbPool().execute(USER_QUERY, [userId]);
    
    if (rows.length === 0) {
        return null;
    }

    const row = rows[0];
    const role = row.user_role;

    // 2. Construir el objeto base del usuario
    let userData = {
        id: row.user_id,
        username: row.user_name || '',
        imageBinary: row.user_img ? Buffer.from(row.user_img).toString('base64') : '',
        usable: row.usable || false,
        role: role
    };

    // 3. Añadir los detalles específicos dependiendo del rol
    // 3. Dentro de getUserById(userId), en el bloque if (role === 'student'):
    if (role === 'student') {
        const [studentRows] = await getDbPool().execute(
            `SELECT autonomy_permission FROM ma_students WHERE user_id = ?;`,
            [userId]
        );
        const rawPerm = studentRows.length > 0 ? studentRows[0].autonomy_permission : 0;
        userData.autonomyPermission = Buffer.isBuffer(rawPerm)
            ? rawPerm[0] === 1
            : Boolean(rawPerm);

        const [dietRows] = await getDbPool().execute(
            `SELECT student_restriction FROM ma_student_diets WHERE student_id = ?;`,
            [userId]
        );
        userData.dietaryRestrictions = dietRows.map(r => r.student_restriction);
    } else if (role !== 'administrator') {
        userData.monitoredStudentIds = await getTutorManagedStudents(userId);
    }

    const userClasses = await getClassesOfUser(userId);
    if (userClasses.length > 0) {
        userData.classes = userClasses;
    }
    
    return userData;
}

/**
 * Obtiene los identificadores de todos los alumnos que un tutor gestiona.
 * @param {number} tutorId 
 * @param {'professional' | 'family-tutor' | undefined} role 
 * @returns {Promise<number[]>}
 */
export async function getTutorManagedStudents(tutorId, role) {
    if(role === undefined) {
        role = await getUserRole(tutorId);
    }
    if (role === 'professional') {
        const [profRows] = await getDbPool().execute(`SELECT managed_student_id FROM ma_professional_management WHERE prof_id = ?;`, [tutorId]);
        return profRows.map(r => r.managed_student_id);
    } else if(role === 'family-tutor') {
        const [tutorRows] = await getDbPool().execute(`SELECT managed_student_id FROM ma_tutor_management WHERE tutor_id = ?;`, [tutorId]);
        return tutorRows.map(r => r.managed_student_id);
    } else {
        return []
    }
}

/**
 * Añade un alumno a la lista de alumnos gestionados por un tutor. 
 * @param {number} tutorId 
 * @param {number} managedStudentId 
 * @returns {Promise<boolean | 'invalid-tutor' | 'invalid-student'>} Devuelve `'invalid-tutor'` si `tutorId` es el identificador de un usuario no tutor, análogamente para `'invalid-student'`; si no, devuelve `true` si dicho alumno no estaba ya gestionado por el profesor.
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
 * Quita un alumno de la lista de alumnos gestionados por un tutor.
 * @param {number} tutorId 
 * @param {number} managedStudentId 
 * @returns Devuelve `'invalid-tutor'` si `tutorId` es el identificador de un usuario no tutor, análogamente para `'invalid-student'`; si no, devuelve `true` si dicho alumno estaba gestionado por el profesor.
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

/**
 * Cambia los datos de un usuario comunes a todos los usuarios.
 * @param {number} userId 
 * @param {string | undefined} username 
 * @param {Buffer | null | undefined} userImgBlob 
 * @returns {Promise<boolean>}
 */
async function setGenericUserData(userId, username, userImgBlob) {
    const updateData = { 
        user_name: username, 
        user_img: userImgBlob 
    }
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_users SET ${queryUpdatePart} WHERE user_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, userId]);
        return (result.affectedRows > 0);
    }
    return false;
}

/**
 * Cambia el permiso o no de autonomía para un alumno.
 * @param {number} userId 
 * @param {boolean} autonomyPermission 
 * @returns {Promise<boolean>}
 */
async function setStudentAutoPermission(userId, autonomyPermission) {
    const role = await getUserRole(userId);
    if (role !== UserRole.STUDENT) {
        return false;
    }
    const QUERY = `UPDATE ma_students SET autonomy_permission = ? WHERE user_id = ?;`;
    await getDbPool().execute(QUERY, [autonomyPermission ? 1 : 0, userId]);
    return true;
}

/**
 * Cambia los datos de un usuario a los dados. Los parámetros `undefined` no se cambian.
 * @param {number} userId 
 * @param {string | undefined} username 
 * @param {Buffer | null | undefined} userImgBlob 
 * @param {boolean | undefined} autonomyPermission 
 * @returns {Promise<boolean | 'invalid'}
 */
export async function setUserData(userId, username, userImgBlob, autonomyPermission) {
    let result = false; 
    if(username !== undefined || userImgBlob !== undefined) {
        result = await setGenericUserData(userId, username, userImgBlob);
    }
    if(autonomyPermission !== undefined) {
        const userIsStudent = await setStudentAutoPermission(userId, autonomyPermission)
        if(!userIsStudent) {
            return 'invalid';
        } else {
            result = true;
        }
    } 
    return result;
}

/**
 * Añade una restricción dietética al alumno dado.
 * @param {number} studentId 
 * @param {string} restriction 
 * @return {Promise<boolean | 'invalid'>}
 */
export async function addStudentDietRestriction(studentId, restriction) {
    const studentRoleCheck = await getUserRole(studentId);
    if(studentRoleCheck != UserRole.STUDENT) {
        return 'invalid';
    }
    
    const DIETARY_RESTRICTION_ADD_QUERY = 'INSERT IGNORE INTO ma_dietary_restrictions (restriction_name) VALUES (?);';
    const _0 = await getDbPool().execute(DIETARY_RESTRICTION_ADD_QUERY, [restriction]);
    const DIETARY_RESTRICTION_ASSIGN_QUERY = 'INSERT IGNORE INTO ma_student_diets (student_id, student_restriction) VALUES (?, ?);';
    const [result, _1] = await getDbPool().execute(DIETARY_RESTRICTION_ASSIGN_QUERY, [studentId, restriction]);

    return (result.affectedRows > 0);
}

/**
 * Elimina una restricción dietética del alumno dado.
 * @param {number} studentId 
 * @param {string} restriction 
 * @return {Promise<boolean | 'invalid'>}
 */
export async function removeStudentDietRestriction(studentId, restriction) {
    const studentRoleCheck = await getUserRole(studentId);
    if(studentRoleCheck != UserRole.STUDENT) {
        return 'invalid';
    }
    
    const QUERY = 'DELETE FROM ma_student_diets WHERE student_id = ? AND student_restriction = ?;';
    const [result, _] = await getDbPool().execute(QUERY, [studentId, restriction]);

    return (result.affectedRows > 0);
}

/**
 * Obtiene todas las restricciones dietéticas registradas en el servidor como una lista para el autocomplete.
 * @returns {Promise<string[]>}
 */
export async function getAllDietRestrictions() {
    const QUERY = `SELECT restriction_name FROM ma_dietary_restrictions;`;
    const [rows, _] = await getDbPool().query(QUERY);
    return rows.map((row) => row.restriction_name);
}

/**
 * Resetea la contraseña de un usuario a la contraseña por defecto.
 * @param {number} userId 
 */
export async function resetUserPassword(userId) {
    const QUERY = `UPDATE ma_users SET pass_hash = ?, pass_salt = ? WHERE user_id = ?;`;
    const [passHash, salt] = getDefaultPassHashAndSalt();
    
    const [result, _] = await getDbPool().execute(QUERY, [passHash, salt, userId]);
    return (result.affectedRows > 0); 
}

/**
 * Obtiene el BLOB de la imagen de perfil correspondiente a un usuario, convertido a _string_ si no es nulo.
 * @param {number} userId 
 */
export async function getUserPfp(userId) {
    const QUERY = `SELECT u.user_img FROM ma_users u WHERE u.user_id = ? AND u.usable = TRUE;`;
    const [rows, _] = await getDbPool().query(QUERY, [userId]);
    if(rows.length !== 1) {
        return null;
    }
    /** @type {Buffer?} */ const imgBlob = rows[0].user_img;
    return imgBlob === null ? null : imgBlob.toString('base64');
}
