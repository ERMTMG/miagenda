import Fastify from 'fastify';
import dbPlugin from './plugins/db.js';
import cookiePlugin from './plugins/cookies.js';
import loginRoutes from './routes/public/login.js';
import adminUserManagerRoutes from './routes/admin/user_management.js';
import publicRoutes from './routes/public/public.js';
import adminClassManagerRoutes from './routes/admin/class_management.js';

/**
 * @returns {Promise<import('fastify').FastifyInstance>}
 */
export async function buildApp() {
    const fastify = Fastify({
        logger: true,
    });

    await fastify.register(dbPlugin);
    await fastify.register(cookiePlugin);

    await fastify.register(publicRoutes, {
        prefix: '/api'
    });

    await fastify.register(loginRoutes, {
        prefix: '/api'
    });

    await fastify.register(adminUserManagerRoutes, {
        prefix: '/api/admin'
    });

    await fastify.register(adminClassManagerRoutes, {
        prefix: '/api/admin'
    });

    return fastify;
}