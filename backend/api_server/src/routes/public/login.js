import * as fastify from 'fastify';
import cookie from '@fastify/cookie';
import login from '../../impl/login.js';

/**
 * Añade las rutas públicas de la API para la función de _login_.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function loginRoutes(fastify) {
    fastify.post('/login', {
        schema: {
            body: {
                type: 'object',
                required: ['username', 'password'],
                additionalProperties: false,
                properties: {
                    username: {
                        type: 'string', 
                        minLength: 4,
                        maxLength: 64
                    },
                    password: {
                        type: 'string',
                        minLength: 8
                    } 
                }
            }
        }
    }, async (request, reply) => {
        // TODO: validar estructura del JSON del cuerpo (se necesita un esquema de ruta)
        /** @type {{username: string, password: string}} */ const body = request.body;
        const sessionId = await login(body.username, body.password);
        if(sessionId !== null) {
            reply.setCookie('sessionId', sessionId, {
                httpOnly: true,
                secure: true,
                sameSite: 'lax',
                path: '/',
            });
            return { success: true };
        } else {
            return { success: false };
        }
    });
}