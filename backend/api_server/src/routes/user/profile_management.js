import { setUserPassword } from "../../impl/profile_management.js";
import { authenticate } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 *  
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function userProfileManagementRoutes(fastify) {
    fastify.addHook('preHandler', authenticate); // No requiere rol, solo usuario autenticado

    fastify.get('/profile', async (request, reply) => { // TODO: completar esto
        return reply.code(501).send({
            error: 'Not implemented'
        });
    });

    fastify.post('/password', {
        schema: {
            body: {
                type: 'object',
                required: ['oldPassword', 'newPassword'],
                additionalProperties: false,
                properties: {
                    oldPassword: {
                        type: 'string',
                        minLength: 8
                    },
                    newPassword: {
                        type: 'string',
                        minLength: 8
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {{ oldPassword: string, newPassword: string }} */ 
        const { oldPassword, newPassword } = request.body;
        const result = await setUserPassword(userId, oldPassword, newPassword);
        return {
            success: result
        };
    })
}