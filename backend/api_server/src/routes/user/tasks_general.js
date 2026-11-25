import { getTaskData, getTaskType, getTaskUserInfo, removeTask, setTaskData } from "../../impl/tasks.js";
import { addTaskStep, removeTaskStep } from "../../impl/task_steps.js"; 
import { getUserRole } from "../../impl/user_management.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { addTaskAlternative, getTaskAlternativeId, removeTaskAlternativeAssociation, replaceTaskAlternative } from "../../impl/task_alternatives.js";
import { request } from "node:http";

/**
 * @typedef {{
 *  name?: string,
 *  thumbnail?: Buffer?,
 * }} TaskChanges
 */
export let TaskChanges = {};

/**
 * 
 * @param {number} userId 
 * @param {number} taskId 
 */
async function isUserAllowedToSeeTask(userId, taskId) {
    const taskUserInfo = await getTaskUserInfo(taskId);
    if(taskUserInfo === null) {
        return false;
    }
    const { studentId: taskStudentId, authorId: taskAuthorId } = taskUserInfo;
    const userRole = await getUserRole(userId);
    if(userRole === UserRole.STUDENT) {
        return userId === taskStudentId;
    } else if(userRole === UserRole.PROFESSIONAL || userRole === UserRole.FAMILY_TUTOR) {
        return userId === taskAuthorId;
    } else {
        return false;
    }
}

/**
 * Define las rutas de la API para la gestión de tareas común (alumnos, profesionales o familiares). PREFIJO: /api/tasks
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function userGeneralTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.STUDENT, UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.get('/:taskId', { // GET /api/tasks/{taskId}, obtiene los detalles completos de una tarea propia o asignada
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
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        if(!(await isUserAllowedToSeeTask(userId, taskId))) {
            return reply.code(400).send({
                error: 'Task not visible'
            });
        }
        const taskData = await getTaskData(taskId);
        if(taskData === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        }
        return taskData;
    })

    fastify.post('/:taskId/steps', { // POST /api/tasks/{taskId}/steps, añade un nuevo paso a una tarea propia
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
                required: ['step', 'beginTime', 'endTime'],
                additionalProperties: false,
                properties: {
                    step: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    },
                    beginTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                    endTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        /** @type {{ step: string, beginTime: string, endTime: string }} */ 
        const { step, beginTime, endTime } = request.body;
        const result = await addTaskStep(taskId, step, beginTime, endTime);
        if(result === 'invalid') {
            return reply.code(400).send({
                error: 'Task steps cannot intersect or exceed task duration'
            });
        } else {
            return { added: result };
        }
    });

    fastify.delete('/:taskId/steps/:stepName', { // DELETE /api/tasks/{taskId}/steps/{stepName}, elimina un paso de una tarea propia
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
        /** @type {number} */ const userId = request.userId;
        /** @type {{ taskId: number, stepName: string }} */ 
        const { taskId, stepName } = request.params;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        const result = await removeTaskStep(taskId, stepName);
        return { removed: result };
    });

    fastify.post('/:taskId/alternative', {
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
                required: ['alternativeId'],
                additionalProperties: false,
                properties: {
                    alternativeId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        /** @type {{ alternativeId: number }} */ const { alternativeId } = request.body;
        if(Number.isNaN(alternativeId)) {
            return reply.code(400).send({
                error: 'Invalid alternative ID'
            });
        }
        const alternativeUserInfo = await getTaskUserInfo(alternativeId);
        if(alternativeUserInfo === null) {
            return reply.code(400).send({
                error: 'Alternative task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Alternative task not owned'
            });
        }

        if(await getTaskType(taskId) !== 'oneshot'
        || await getTaskType(alternativeId) !== 'oneshot') {
            return reply.code(400).send({
                error: 'Tasks with alternatives must be oneshot'
            });
        }

        const result = await addTaskAlternative(taskId, alternativeId);
        return { added: result };
    });

    fastify.get('/:taskId/alternative', {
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
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        const alternativeId = await getTaskAlternativeId(taskId);
        if(alternativeId === null) {
            return { id: null };
        }
        const alternativeTaskData = await getTaskData(alternativeId);
        return {
            id: alternativeId,
            ...alternativeTaskData
        };
    });

    fastify.put('/:taskId/alternative', {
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
                required: ['alternativeId'],
                additionalProperties: false,
                properties: {
                    alternativeId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        /** @type {{ alternativeId: number }} */ const { alternativeId } = request.body;
        if(Number.isNaN(alternativeId)) {
            return reply.code(400).send({
                error: 'Invalid alternative ID'
            });
        }
        const alternativeUserInfo = await getTaskUserInfo(alternativeId);
        if(alternativeUserInfo === null) {
            return reply.code(400).send({
                error: 'Alternative task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Alternative task not owned'
            });
        }

        if(await getTaskType(taskId) !== 'oneshot'
        || await getTaskType(alternativeId) !== 'oneshot') {
            return reply.code(400).send({
                error: 'Tasks with alternatives must be oneshot'
            });
        }

        const result = await replaceTaskAlternative(taskId, alternativeId);
        return { modified: result };
    });

    fastify.delete('/:taskId/alternative', {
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
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        const result = await removeTaskAlternativeAssociation(taskId);
        return { removed: result };
    });

    fastify.put('/:taskId', { // PUT /api/tasks/{taskId}, modifica los datos de una tarea propia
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
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }
        /**
         * @type {{
         *  name?: string,
         *  thumbnail?: string?,
         *  descriptionMode?: 'txt' | 'pictogram' | 'audio',
         *  description?: string?,
         * }}
         */
        const taskChangesRaw = request.body;
        /** @type {TaskChanges} */ const taskChanges = {
            name: taskChangesRaw.name,
            thumbnail: (typeof taskChangesRaw.thumbnail !== 'string' ? taskChangesRaw.thumbnail : Buffer.from(taskChangesRaw.thumbnail, 'base64')),
        };
        const result = await setTaskData(taskId, taskChanges);
        return { modified: result };
    })

    fastify.delete('/:taskId', { // DELETE /api/tasks/{taskId}, elimina una tarea propia
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    },
                }
            },
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        const removed = await removeTask(taskId);
        return { removed };
    });
}