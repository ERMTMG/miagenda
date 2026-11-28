import { error } from "node:console";
import { createNewStudentTask, getStudentTasks, getTaskType, getTaskUserInfo, toggleTaskCompletion } from "../../impl/tasks.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { toggleTaskStepCompletion } from "../../impl/task_steps.js";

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

        const tasks = await getStudentTasks(studentId, untilTime);
        return {
            total: tasks.length,
            tasks
        };
    });

    fastify.post('/tasks', { // POST /api/student/tasks, crea una tarea nueva para sí
        schema: {
            body: {
                type: 'object',
                required: ['name', 'thumbnail', 'beginTime', 'duration'],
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
        /** @type {number} */ const studentId = request.userId;
        /** 
         * @type {{
         *  name: string,
         *  thumbnail: string | null,
         *  descriptionMode: 'txt' | 'pictogram' | 'audio',
         *  description: string | null,
         *  beginTime: string,
         *  duration: string
         * }}  */ 
        const body = request.body
        /** @type {TaskCreationData} */ const taskCreationData = {
            title: body.name,
            thumbnail: (body.thumbnail === null) ? null : Buffer.from(body.thumbnail, 'base64'),
            beginTime: new Date(body.beginTime),
            duration: body.duration
        }
        const taskId = await createNewStudentTask(studentId, studentId, taskCreationData, 'offschool');
        if(taskId === 'schooltime') {
            return reply.code(400).send({
                error: 'Task must be outside school time'
            });
        } else if(taskId === 'intersect') {
            return reply.code(400).send({
                error: 'Task must not intersect others'
            });
        }
        return { taskId };
    })

    fastify.post('/tasks/:taskId/completed', { // POST /api/student/tasks/{taskId}/completed, marca una tarea como completada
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
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        const taskUserCheck = await getTaskUserInfo(taskId);
        if(taskUserCheck === null || taskUserCheck.studentId !== studentId) {
            return reply.code(400).send({
                error: 'Task does not exist or not assigned'
            });
        }
        const taskTypeCheck = await getTaskType(taskId);
        if(taskTypeCheck !== 'oneshot') {
            return reply.code(400).send({
                error: 'Invalid task type'
            });
        }
        const result = await toggleTaskCompletion(taskId);
        return { completed: result };
    })
    
    fastify.post('/:taskId/steps/:stepName/complete', {
        schema: {
            params: {
                type: 'object',
                required: ['taskId', 'stepName'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    },
                    stepName: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    }
                }
            },
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {{ taskId: number, stepName: string }} */ 
        const { taskId, stepName } = request.params;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserCheck = await getTaskUserInfo(taskId);
        if(taskUserCheck === null || taskUserCheck.studentId !== studentId) {
            return reply.code(400).send({
                error: 'Task does not exist or not assigned'
            });
        }

        const taskType = await getTaskType(taskId);
        if(taskType !== 'oneshot') {
            return reply.code(400).send({
                error: 'Task not oneshot'
            });
        }
        
        const result = await toggleTaskStepCompletion(taskId, stepName);
        return { completed: result }
    });
}