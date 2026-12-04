import { canUserSeeVirtualTask, getVirtualTaskDetails, getVirtualTasksForStudent, realizeVirtualTask } from "../../impl/virtual_tasks.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * Define las rutas de la API para la gestión de tareas virtuales/sugeridas a alumnos. PREFIJO: /api/student
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function studentVirtualTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.STUDENT));

    fastify.get('/virtualTasksPool', { // GET /api/student/virtualTasksPool, ver todas las tareas virtuales sugeridas a un alumno o a sus clases para un día
        schema: {
            querystring: {
                type: 'object',
                required: ['forDay'],
                additionalProperties: false,
                properties: {
                    forDay: {
                        type: 'string',
                        format: 'date',
                    }
                }
            }
        }
    }, async (request, _) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {string} */ const day = request.query.forDay;
        const dayDate = new Date(day + 'T12:00:00.000Z');
        let weekDay = '';
        switch(dayDate.getDay()) {
            case 0: weekDay = 'D'; break;
            case 1: weekDay = 'L'; break;
            case 2: weekDay = 'M'; break;
            case 3: weekDay = 'X'; break;
            case 4: weekDay = 'J'; break;
            case 5: weekDay = 'V'; break;
            case 6: weekDay = 'S'; break;
        }

        const virtualTasks = await getVirtualTasksForStudent(studentId, weekDay);
        return {
            total: virtualTasks.length,
            virtualTasks: virtualTasks
        };
    });

    fastify.get('/virtualTasksPool/:taskId', { // GET /api/student/virtualTasksPool/:taskId, ver detalles de una tarea virtual especifica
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
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        if(!(await canUserSeeVirtualTask(studentId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        } 
        const virtualTaskDetails = await getVirtualTaskDetails(virtualTaskId);
        return virtualTaskDetails;
    });

    fastify.post('/virtualTasksPool/:taskId/realize', { // POST /api/student/virtualTasksPool/:taskId/realize, transformar tarea virtual en tarea real para un día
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
                required: ['forDay'],
                additionalProperties: false,
                properties: {
                    forDay: {
                        type: 'string',
                        format: 'date'
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const studentId = request.userId;
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        /** @type {Date}   */ const forDay = request.body.forDay;

        if(!(await canUserSeeVirtualTask(studentId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        } 

        const result = await realizeVirtualTask(virtualTaskId, forDay, studentId);
        if(result === 'date') {
            return reply.code(400).send({
                error: 'Invalid date for task'
            });
        } else if(result === 'intersect') {
            return reply.code(400).send({
                error: 'Task intersects existing tasks'
            });
        } else if(result === 'invalid') {
            return reply.code(500).send({
                error: 'Unreachable condition reached'
            });
        } 
        return { taskId: result };
    })
}