import { getDbPool } from "../db_pool.js";
import { StudentConfigChanges } from "../routes/student/config.js";

/**
 * @typedef {{
 *  fontSize: 'xs' | 's' | 'm' | 'l' | 'xl',
 *  buttonSize: 'xs' | 's' | 'm' | 'l' | 'xl',
 *  representationMode: 'txt' | 'pictogram' | 'audio',
 *  taskTimeView: 'timer' | 'progressbar' | 'none',
 *  buttonPosition: number,
 *  theme: 'light' | 'dark',
 *  themeColor: 'blue' | 'red' | 'green' | 'orange' | 'purple',
 *  alternateProfilePic: Buffer?
 * }} StudentConfig
 */
export let StudentConfig = {};

/**
 * Obtiene un objeto detallando la configuración del estudiante dado.
 * @param {number} studentId 
 * @returns {Promise<StudentConfig>}
 */
export async function getStudentConfig(studentId) {
    const QUERY = `SELECT * FROM ma_student_config WHERE student_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId]);
    const rawConfig = rows[0];
    return {
        fontSize: rawConfig.font_size,
        buttonSize: rawConfig.button_size,
        representationMode: rawConfig.representation_mode,
        taskTimeView: rawConfig.task_time_view,
        buttonPosition: rawConfig.buttonPosition,
        theme: rawConfig.theme,
        themeColor: rawConfig.theme_color,
        alternateProfilePic: rawConfig.alternate_profile_picture
    };
}

/**
 * Comprueba si el estudiante dado tiene permiso de autonomía para cambiar su propia configuración.
 * @param {number} studentId 
 */
export async function hasStudentAutonomyPermission(studentId) {
    const QUERY = `SELECT autonomy_permission FROM ma_students WHERE user_id = ?;`;
    const [rows, _] = await getDbPool().query(QUERY, [studentId]);
    if(rows.length != 1) {
        return 'invalid';
    }
    return Boolean(rows[0].autonomy_permission);
}

/**
 * Hace los cambios especificados a la configuración del estudiante dado
 * @param {number} studentId 
 * @param {StudentConfigChanges} configChanges 
 */
export async function setStudentConfig(studentId, configChanges) {
    const updateData = {
        font_size: configChanges.fontSize,
        button_size: configChanges.buttonSize,
        representation_mode: configChanges.representationMode,
        task_time_view: configChanges.taskTimeView,
        buttonPosition: configChanges.buttonPosition,
        theme: configChanges.theme,
        theme_color: configChanges.themeColor,
        alternate_profile_picture: configChanges.alternateProfilePic
    };
    const updatedFields = Object.keys(updateData).filter((k) => updateData[k] !== undefined);
    const updateValues = updatedFields.map((k) => updateData[k]);
    if(updatedFields.length > 0) {
        const queryUpdatePart = updatedFields.map((k) => `\`${k}\` = ?`).join(', ');
        const QUERY = `UPDATE ma_student_config SET ${queryUpdatePart} WHERE student_id = ?;`;

        const [result, _] = await getDbPool().execute(QUERY, [...updateValues, studentId]);
        return (result.affectedRows > 0);
    }
    return false;
}