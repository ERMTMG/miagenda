import { getDbPool } from "../db_pool.js";
import { argon2, argon2Sync } from "node:crypto";

/**
 * @typedef {{
 *  id: string,
 *  passHash: string,
 *  passSalt: string
 * }} UserLoginData
 * @param {string} username 
 * @returns {Promise<UserLoginData[]>}
 */
async function getUserLoginData(username) {
    const QUERY = `SELECT CONVERT(u.user_id, CHAR) id, u.pass_hash, u.pass_salt
    FROM ma_users u
    WHERE u.user_name = ? AND u.usable = 1;`
    /** @type {[object[], _]} */ const [rows, _] = await getDbPool().query(QUERY, [username]);
    return rows.map((row) => { 
        return { id: row.id, passHash: row.pass_hash, passSalt: row.pass_salt };
    });
}


// const SIMD_FILENAME = './node_modules/argon2id/dist/simd.wasm';
// const NON_SIMD_FILENAME = './node_modules/argon2id/dist/no-simd.wasm';

// const argon2id = await setupWasm(
//     (importObject) =>
//         WebAssembly.instantiate(
//             fs.readFileSync(SIMD_FILENAME),
//             importObject
//         ),
//     (importObject) =>
//         WebAssembly.instantiate(
//             fs.readFileSync(NON_SIMD_FILENAME),
//             importObject
//         )
// );

/**
 * @param {string} username 
 * @param {string} password
 * @returns {Promise<string | null>}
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
 * 
 * @param {string} userId
 * @return {Promise<string>} 
 */
async function createNewSession(userId) {
    const QUERY = `INSERT INTO 
        ma_sessions(session_id, user_id, creation_time, last_activity_time)
    VALUES (?, CONVERT(?, INT), CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP());`;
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