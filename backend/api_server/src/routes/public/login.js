import * as fastify from 'fastify';
import login from '../../impl/login.js';

/**
 * Añade las rutas públicas para la función de login.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function loginRoutes(fastify) {
    fastify.post('/login', async (request, reply) => {
        // TODO: validar estructura del JSON del cuerpo (se necesita un esquema de ruta)
        /** @type {{username: string, passwordHash: string}} */ const body = request.body;
        const sessionId = login(body.username, body.passwordHash);
        reply.setCookie('session-id', sessionId, {
            httpOnly: true,
            secure: true,
            sameSite: 'lax',
            path: '/',
        });
        return { success: true };
    });
}