
import { createNewStudentTask, getStudentTasks } from "../../impl/tasks.js";
import { checkTutorManagement } from "../../impl/tutor_management.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { TaskCreationData } from "../student/tasks.js";
import { error } from "node:console";

/**
 * Define las rutas de la API para la gestión de tareas por parte de tutores (profesionales o familiares). PREFIJO: /api/tutor
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function tutorTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.get('/managedStudents/:studentId/tasks', { // GET /api/tutor/managedStudents/{studentId}/tasks, obtiene todas las tareas de un alumno
        schema: {
            querystring: {
                type: 'object',
                properties: {
                    until: {
                        type: 'string',
                        format: 'date-time'
                    }
                }
            },
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const studentId = request.params.studentId;
        /** @type {string | undefined} */ const untilTimeStr = request.query.until;
        const defaultLimit = new Date();
        defaultLimit.setDate(defaultLimit.getDate() + 7); // Fecha por defecto: hoy más siete días
        const untilTime = untilTimeStr ? new Date(untilTimeStr) : defaultLimit;
        const [managementCheck, _] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }

        const tasks = await getStudentTasks(studentId, untilTime);
        return {
            total: tasks.length,
            tasks
        };
    });

    fastify.post('/managedStudents/:studentId/tasks', { // POST /api/tutor/managedStudents/{studentId}/tasks, publica una nueva tarea
        schema: {
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            },
            body: {
                type: 'object',
                required: ['name', 'thumbnail', 'descriptionMode', 'description', 'beginTime', 'duration'],
                additionalProperties: false,
                properties: {
                    name: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255,
                    },
                    thumbnail: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    descriptionMode: {
                        type: 'string',
                        enum: ['txt', 'pictogram', 'audio']
                    },
                    description: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    beginTime: {
                        type: 'string',
                        format: 'date-time',
                    },
                    duration: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {{ studentId: number }} */ const { studentId } = request.params;
        /** 
         * @type {{
         *  name: string,
         *  thumbnail: string | null,
         *  descriptionMode: 'txt' | 'pictogram' | 'audio',
         *  description: string | null,
         *  beginTime: string,
         *  duration: string
         * }}  */ 
        const body = request.body;
        /** @type {TaskCreationData} */ const taskCreationData = {
            title: body.name,
            thumbnail: (body.thumbnail === null) ? null : Buffer.from(body.thumbnail, 'base64'),
            descriptionMode: body.descriptionMode,
            description: (body.description === null) ? null : Buffer.from(body.description, 'base64'),
            beginTime: new Date(body.beginTime),
            duration: body.duration
        };
        const [managementCheck, tutorRole] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        const taskId = await createNewStudentTask(
            studentId, 
            tutorId, 
            taskCreationData, 
            (tutorRole === UserRole.PROFESSIONAL) ? 'onschool' : 'offschool'
        );
        if(taskId === 'schooltime') {
            return reply.code(400).send({
                error: (tutorRole === UserRole.PROFESSIONAL) ? 'Task must be within school time' : 'Task must be outside school time'
            });
        } else if(taskId === 'intersect') {
            return reply.code(400).send({
                error: 'Task must not intersect others'
            });
        }
        return { taskId };
    });
}