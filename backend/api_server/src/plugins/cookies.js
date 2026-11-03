import cookie from '@fastify/cookie';
import * as fast from 'fastify';
import fp from 'fastify-plugin';

/**
 * Función que se encarga de hacer el _plugin_ de cookies disponible.
 * @param {fast.FastifyInstance} fastify 
 */
async function cookiePlugin(fastify) {
    await fastify.register(cookie);
}

export default fp(cookiePlugin);