import { authenticate, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';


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
        return reply.code(405).send({
            error: 'Not implemented'
        });
    });
}