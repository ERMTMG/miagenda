import { canUserSeeTask, createNewStudentTask, getStudentTasksList, removeTask, setTaskData, setTaskAsCompleted, setTaskAsIncomplete } from "../../impl/tasks.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/** 
 * @typedef {{
 *  title: string,
 *  thumbnail: Buffer | null,
 *  beginTime: Date,
 *  duration: string
 * }} TaskCreationData
*/
export let TaskCreationData = {};

/**
 * @typedef {{
 *  title?: string,
 *  thumbnail?: Buffer?,
 * }} TaskChanges
 */
export let TaskChanges = {};

/**
 * Define las rutas de la API para la gestión de tareas por parte de alumnos. PREFIJO: /api/student
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function studentTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.STUDENT));

    fastify.get('/tasks', { // GET /api/student/tasks, obtiene todas sus tareas pendientes
        schema: {
            querystring: {
                type: 'object',
                properties: {
                    until: {
                        type: 'string',
                        format: 'date-time'
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {string | undefined} */ const untilTimeStr = request.query.until;
        const defaultLimit = new Date();
        defaultLimit.setDate(defaultLimit.getDate() + 7); // Fecha por defecto: hoy más siete días
        const untilTime = untilTimeStr ? new Date(untilTimeStr) : defaultLimit;
        if(isNaN(untilTime.getTime())) {
            return reply.code(400).send({
                error: 'Invalid date'
            });
        }
        const tasks = await getStudentTasksList(studentId, untilTime);
        return {
            total: tasks.length,
            tasks
        };
    });

    fastify.post('/tasks', { // POST /api/student/tasks, crea una tarea nueva para sí
        schema: {
            body: {
                type: 'object',
                required: ['title', 'thumbnail', 'beginDateTime', 'duration'],
                additionalProperties: false,
                properties: {
                    title: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255,
                    },
                    thumbnail: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    beginDateTime: {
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
        /** @type {number} */ const studentId = request.userId;
        /** 
         * @type {{
         *  title: string,
         *  thumbnail: string | null,
         *  beginDateTime: string,
         *  duration: string
         * }}  */ 
        const body = request.body
        /** @type {TaskCreationData} */ const taskCreationData = {
            title: body.title,
            thumbnail: (body.thumbnail === null) ? null : Buffer.from(body.thumbnail, 'base64'),
            beginTime: new Date(body.beginDateTime),
            duration: body.duration
        }
        if(isNaN(taskCreationData.beginTime.getTime())) {
            return reply.code(400).send({
                error: 'Invalid date'
            });
        }

        const result = await createNewStudentTask(studentId, taskCreationData);
        if(result === null) {
            return reply.code(400).send({
                error: 'Task must not intersect others'
            });
        }
        return {
            taskId: result
        }
    })

    fastify.post('/tasks/:taskId/complete', { // POST /api/student/tasks/{taskId}/completed, marca una tarea como completada
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
            body: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    emotion: {
                        type: 'string',
                        enum: ['happy', 'bored', 'tired', 'scared', 'angry', 'bad']
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        /** @type {string | undefined} */ const completionEmotion = request.body.emotion;
        if(!(await canUserSeeTask(studentId, taskId))) { // Sabemos que es estudiante -> es autor
            return reply.code(400).send({
                error: 'User can not access task'
            });
        }
        const result = await setTaskAsCompleted(taskId, completionEmotion);
        return { success: result };
    });

    fastify.post('/tasks/:taskId/uncomplete', { // POST /api/student/tasks/{taskId}/completed, marca una tarea como incompleta
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(!(await canUserSeeTask(studentId, taskId))) { // Sabemos que es estudiante -> es autor
            return reply.code(400).send({
                error: 'User can not access task'
            });
        }

        const result = await setTaskAsIncomplete(taskId);
        return { success: result };
    })

    fastify.put('/tasks/:taskId', { // PUT /api/student/tasks/{taskId}, modifica los datos de una tarea
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
            body: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    title: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255,
                    },
                    thumbnail: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(!(await canUserSeeTask(studentId, taskId))) { // Sabemos que es estudiante -> es autor
            return reply.code(400).send({
                error: 'User can not access task'
            });
        }
        /** @type {{ title?: string, thumbnail?: string? }} */
        const { title, thumbnail: thumbnailRaw } = request.body;
        const taskChanges = {
            title,
            thumbnail: (typeof thumbnailRaw !== 'string') ? thumbnailRaw : Buffer.from(thumbnailRaw, 'base64')
        };
        const result = await setTaskData(taskId, taskChanges);
        return { modified: result };
    });

    fastify.delete('/tasks/:taskId', { // DELETE /api/student/tasks/{taskId}, elimina una tarea cread
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(!(await canUserSeeTask(studentId, taskId))) { // Sabemos que es estudiante -> es autor
            return reply.code(400).send({
                error: 'User can not access task'
            });
        }
        const result = await removeTask(taskId);
        return { removed: result };
    });
}