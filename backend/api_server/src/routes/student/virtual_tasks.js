import { getVirtualTasksForStudent } from "../../impl/virtual_tasks.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * 
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function studentVirtualTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.STUDENT));

    fastify.get('/virtualTasksPool', {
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
}