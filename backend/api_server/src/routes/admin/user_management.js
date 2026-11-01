import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * @param {fastify.FastifyInstance} fastify
 */
export default async function adminUserManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    fastify.post('/users', (request, reply) => {

    });
}