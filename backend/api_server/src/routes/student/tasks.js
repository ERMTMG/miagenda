import { getStudentTasks } from "../../impl/tasks.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * 
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function studentTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.STUDENT));

    fastify.get('/tasks', {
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
}