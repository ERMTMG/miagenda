import { getDbPool } from "../db_pool.js";
import { UserRole } from "../middleware/authentication.js";
import { getUserRole } from "./user_management.js";

/**
 * Comprueba si el tutor dado gestiona o no a un alumno dado, también especificando el rol del tutor.
 * @param {number} tutorId 
 * @param {number} studentId 
 * @returns {Promise<[boolean | 'invalid', UserRole]>} El primer elemento es `true` si el tutor gestiona al alumno, `false` si no e `'invalid'` si no existe. El segundo elemento es el rol del tutor.
 */
export async function checkTutorManagement(tutorId, studentId) {
    const tutorRole = await getUserRole(tutorId);
    if(tutorRole === UserRole.PROFESSIONAL) {
        const QUERY = `SELECT 1 FROM ma_professional_management WHERE prof_id = ? AND managed_student_id = ?;`
        const [rows, _] = await getDbPool().query(QUERY, [tutorId, studentId]);
        return [(rows.length > 0), UserRole.PROFESSIONAL];
    } else if(tutorRole === UserRole.FAMILY_TUTOR) {
        const QUERY = `SELECT 1 FROM ma_tutor_management WHERE tutor_id = ? AND managed_student_id = ?;`
        const [rows, _] = await getDbPool().query(QUERY, [tutorId, studentId]);
        return [(rows.length > 0), UserRole.FAMILY_TUTOR];
    } else {
        return 'invalid';
    }
}