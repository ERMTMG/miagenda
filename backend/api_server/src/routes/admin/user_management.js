import { getUserCount, getUserList } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * @param {fastify.FastifyInstance} fastify
 */
export default async function adminUserManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    fastify.post('/users', (request, reply) => { // POST /users, añade nuevo usuario

    });

    fastify.get('/users', async (request, reply) => { // GET /users, lista usuarios
        const DEFAULT_PAGE_SIZE = 32;
        const MAX_PAGE_SIZE = 128;

        /** @type {string | undefined} */ let pageNumberRaw = request.query.page;
        let pageNumber = Math.round(Number(pageNumberRaw) || 1);
        pageNumber = Math.max(1, pageNumber);

        /** @type {string | undefined} */ let pageSizeRaw = request.query.pageSize;
        let pageSize = Math.round(Number(pageSizeRaw) || DEFAULT_PAGE_SIZE);
        pageSize = Math.min(pageSize, MAX_PAGE_SIZE);

        const users = await getUserList(pageNumber, pageSize);
        const userCount = await getUserCount();
        const totalPages = Math.ceil(userCount / pageSize);

        return {
            users,
            page: pageNumber,
            pageSize: pageSize,
            totalUsers: userCount,
            totalPages
        }
    });
}