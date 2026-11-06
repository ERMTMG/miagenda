import { getDbPool } from "../db_pool.js";
import { argon2, argon2Sync } from "node:crypto";

/**
 * Obtiene los datos de _login_ de todos los usuarios cuyo nombre coincida con el dado: su identificador, el _hash_ y la sal de su contraseña. La lista estará vacía si ningún usuario tiene dicho nombre.
 * @typedef {{
 *  id: number,
 *  passHash: string,
 *  passSalt: string
 * }} UserLoginData
 * @param {string} username 
 * @returns {Promise<UserLoginData[]>}
 */
async function getUserLoginData(username) {
    const QUERY = `SELECT u.user_id, u.pass_hash, u.pass_salt
    FROM ma_users u
    WHERE u.user_name = ? AND u.usable = 1;`
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [username]);
    return rows.map((row) => { 
        return { id: row.user_id, passHash: row.pass_hash, passSalt: row.pass_salt };
    });
}

/**
 * Realiza la comprobación de _login_, buscando el ID del usuario para el que dicho nombre y contraseña coinciden.
 * @param {string} username 
 * @param {string} password
 * @returns {Promise<number | null>} Devuelve `null` si el intento de _login_ falla (si no hay ningún usuario con ese nombre y contraseña).
 */
async function getValidLogin(username, password) {
    const potentialMatches = await getUserLoginData(username);
    for(const potentialMatch of potentialMatches) {
        const hashArr = argon2Sync('argon2id', {
            message: password,
            nonce: potentialMatch.passSalt,
            parallelism: 1,
            memory: 2 ** 16,
            passes: 2,
            tagLength: 32, 
        });
        const hash = hashArr.toString('hex');
        if(hash === potentialMatch.passHash) { 
            return potentialMatch.id;
        }
        console.log(`${hash} != ${potentialMatch.passHash}`)
    }
    return null; // Se han visto todos los posibles usuarios que podría ser, no es ninguno
}

/**
 * Crea una nueva sesión para el usuario dado y devuelve su identificador.
 * @param {number} userId
 * @return {Promise<string>} 
 */
async function createNewSession(userId) {
    const QUERY = `INSERT INTO 
        ma_sessions(session_id, user_id, creation_time, last_activity_time)
    VALUES (?, ?, CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());`;
    const sessionCode = crypto.randomUUID().replaceAll('-', ''); // Cadena hex de 32 caracteres aleatorios. Es casi imposible que dos UUIDs colisionen por casualidad
    try {
        await getDbPool().execute(QUERY, [sessionCode, userId]);
    } catch(error) {
        console.error('Error creando sesión:', error);
    }
    return sessionCode;
}

/**
 * Función que implementa el inicio de sesión.
 * @param {string} username 
 * @param {string} password
 * @returns {Promise<string | null>} La ID de sesión creada
 */
export default async function login(username, password) {
    const userId = await getValidLogin(username, password);
    if(userId === null) {
        return null;
    }
    const sessionCode = await createNewSession(userId);
    return sessionCode;
}