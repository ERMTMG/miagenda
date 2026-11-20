import { argon2Sync } from "node:crypto";
import { getDbPool } from "../db_pool.js";

/**
 * Valida que la contraseña introducida por un usuario coincida con el _hash_ registrado, devolviendo la sal correspondiente. Usado como función auxiliar para el cambio de contraseña
 * @param {number} userId 
 * @param {string} password 
 * @returns {Promise<string | null>} 
 */
async function validatePassword(userId, password) {
    const HASH_GETTER_QUERY = `SELECT pass_hash, pass_salt FROM ma_users WHERE user_id = ?;`;
    const [rows, _] = await getDbPool().query(HASH_GETTER_QUERY, [userId]);
    if(rows.length != 1) {
        return null; // no existe ningún usuario como tal
    }
    /** @type {{ pass_hash: string pass_salt: string }} */
    const { pass_hash: targetHash, pass_salt: salt } = rows[0];
    const passwordHashBuf = argon2Sync('argon2id', {
        message: password,
        nonce: salt,
        parallelism: 1,
        memory: 2 ** 16,
        passes: 2,
        tagLength: 32
    });
    const passwordHash = passwordHashBuf.toString('hex');
    if(passwordHash.trim() !== targetHash.trim()) {
        return null;
    } else {
        return salt;
    }
}

/**
 * Cambia la contraseña del usuario especificado, siempre que la vieja contraseña sea correcta.
 * @param {number} userId 
 * @param {string} oldPassword 
 * @param {string} newPassword 
 * @returns {Promise<boolean>} Devuelve `true` solo si la contraseña anterior era válida.
 */
export async function setUserPassword(userId, oldPassword, newPassword) {
    const salt = await validatePassword(userId, oldPassword);
    if(salt === null) {
        return false;
    }
    const newPassHashBuf = argon2Sync('argon2id', {
        message: newPassword,
        nonce: salt,
        parallelism: 1,
        memory: 2 ** 16,
        passes: 2,
        tagLength: 32
    });
    const newPassHash = newPassHashBuf.toString('hex');
    const PASS_SET_QUERY = `UPDATE ma_users SET pass_hash = ? WHERE user_id = ?;`;

    const [result, _] = await getDbPool().execute(PASS_SET_QUERY, [newPassHash, userId]);
    return (result.affectedRows > 0);
}