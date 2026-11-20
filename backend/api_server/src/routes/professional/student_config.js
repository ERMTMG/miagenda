import { getStudentConfig, hasStudentAutonomyPermission, setStudentConfig } from "../../impl/student_config.js";
import { checkTutorManagement } from "../../impl/tutor_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * Define las rutas de la API para la gestión de configuración por parte de profesionales. PREFIJO: /api/professional
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function professionalStudentConfigRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.PROFESSIONAL));

    fastify.get('/managedStudents/:studentId/config', { // GET /api/professional/managedStudents/{studentId}/config, obtiene la configuración de un alumno gestionado
        schema: {
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => { 
        /** @type {number} */ const profId = request.userId;
        /** @type {number} */ const studentId = request.params.studentId;
        const [managementCheck] = await checkTutorManagement(profId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        const config = await getStudentConfig(studentId);
        return { ...config };
    });

    fastify.put('/managedStudents/:studentId/config', { // PUT /api/professional/managedStudents/{studentId}/config, modifica la configuración de un alumno gestionado
        schema: {
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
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
        const profId = request.userId;
        const studentId = request.params.studentId;
        const [managementCheck] = await checkTutorManagement(profId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        const studentAutonomyCheck = await hasStudentAutonomyPermission(studentId);
        if(studentAutonomyCheck !== false) {
            return reply.code(400).send({
                error: 'Student is autonomous'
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