import { getDbPool } from "../db_pool.js";
import { argon2, argon2Sync } from "node:crypto";

/**
 * Obtiene los datos de _login_ del usuario cuyo nombre coincida con el dado: su identificador, el _hash_ y la sal de su contraseña. Devuelve `null` si ningún usuario tiene dicho nombre
 * @typedef {{
 *  id: number,
 *  passHash: string,
 *  passSalt: string
 * }} UserLoginData
 * @param {string} username 
 * @returns {Promise<UserLoginData | null>}
 */
async function getUserLoginData(username) {
    const QUERY = `SELECT u.user_id, u.pass_hash, u.pass_salt
    FROM ma_users u
    WHERE u.user_name = ? AND u.usable = 1;`
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [username]);
    if(rows.length === 0) {
        return null;
    } else {
        const { user_id: id, pass_hash: passHash, pass_salt: passSalt } = rows[0];
        return { id, passHash, passSalt };
    }
}

/**
 * Realiza la comprobación de _login_, buscando el ID del usuario para el que dicho nombre y contraseña coinciden.
 * @param {string} username 
 * @param {string} password
 * @returns {Promise<number | null>} Devuelve `null` si el intento de _login_ falla (si no hay ningún usuario con ese nombre ó las contraseñas no coinciden).
 */
async function getValidLogin(username, password) {
    const match = await getUserLoginData(username);
    if(match === null) {
        return null;
    } else {
        const hashArr = argon2Sync('argon2id', {
            message: password,
            nonce: match.passSalt,
            parallelism: 1,
            memory: 2 ** 16,
            passes: 2,
            tagLength: 32, 
        });
        const hash = hashArr.toString('hex');
        if(hash === match.passHash) { 
            return match.id;
        } else {
            return null;
        }
    }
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

/**
 * Elimina la sesión con el código dado, invalidándola en el servidor.
 * @param {string} sessionId 
 */
export async function invalidateSession(sessionId) {
    const QUERY = `DELETE FROM ma_sessions WHERE session_id = ?;`;
    const [result, _] = await getDbPool().execute(QUERY, [sessionId]);
    return (result.affectedRows > 0); 
}