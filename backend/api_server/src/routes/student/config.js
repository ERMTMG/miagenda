import { getStudentConfig, hasStudentAutonomyPermission, setStudentConfig } from "../../impl/student_config.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * @typedef {{
 *  fontSize?: 'xs' | 's' | 'm' | 'l' | 'xl',
 *  buttonSize?: 'xs' | 's' | 'm' | 'l' | 'xl',
 *  representationMode?: 'txt' | 'pictogram' | 'audio',
 *  taskTimeView?: 'timer' | 'progressbar' | 'none',
 *  buttonPosition?: number,
 *  theme?: 'light' | 'dark',
 *  themeColor?: 'blue' | 'red' | 'green' | 'orange' | 'purple',
 *  alternateProfilePic?: Buffer?
 * }} StudentConfigChanges
 */
export let StudentConfigChanges = {};

/**
 * Define las rutas de la API para la gestión de configuración por parte de alumnos. PREFIJO: /api/student
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function studentConfigRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.STUDENT));

    fastify.get('/config', { }, async (request, _) => { // GET /api/student/config, obtiene su propia configuración
        /** @type {number} */ const studentId = request.userId;
        const config = await getStudentConfig(studentId);
        return { ...config };
    })

    fastify.put('/config', { // PUT /api/student/config, modifica su propia configuración si tiene autonomía
        schema: {
            body: {
                "type": "object",
                "required": [],
                "additionalProperties": false,
                "properties": {
                    "fontSize": {
                        "type": "string",
                        "enum": ["xs", "s", "m", "l", "xl"]
                    },
                    "buttonSize": {
                        "type": "string",
                        "enum": ["xs", "s", "m", "l", "xl"]
                    },
                    "representationMode": {
                        "type": "string",
                        "enum": ["txt", "pictogram", "audio"]
                    },
                    "taskTimeView": {
                        "type": "string",
                        "enum": ["timer", "progressbar", "none"]
                    },
                    "buttonPosition": {
                        "type": "integer"
                    },
                    "theme": {
                        "type": "string",
                        "enum": ["light", "dark"]
                    },
                    "themeColor": {
                        "type": "string",
                        "enum": ["blue", "red", "green", "orange", "purple"]
                    },
                    "alternateProfilePic": {
                        "type": "string",
                        "contentEncoding": "base64",
                        nullable: true
                    }
                },
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        const autonomyPermissionCheck = await hasStudentAutonomyPermission(studentId);
        if(autonomyPermissionCheck !== true) {
            return reply.code(400).send({
                error: 'No autonomy permission'
            });
        }
        /** 
        * @type {{
        *  fontSize?: 'xs' | 's' | 'm' | 'l' | 'xl',
        *  buttonSize?: 'xs' | 's' | 'm' | 'l' | 'xl',
        *  representationMode?: 'txt' | 'pictogram' | 'audio',
        *  taskTimeView?: 'timer' | 'progressbar' | 'none',
        *  buttonPosition?: number,
        *  theme?: 'light' | 'dark',
        *  themeColor?: 'blue' | 'red' | 'green' | 'orange' | 'purple',
        *  alternateProfilePic?: string?
        * }} */ 
        const { alternateProfilePic: alternatePfpRaw, ...tmpConfigChanges } = request.body;
        const alternateProfilePic = (alternatePfpRaw === null || alternatePfpRaw === undefined) 
                                    ? alternatePfpRaw 
                                    : Buffer.from(alternatePfpRaw, 'base64');
        const configChanges = { alternateProfilePic, ...tmpConfigChanges };
        const result = await setStudentConfig(studentId, configChanges);
        return { modified: result };
    })
}