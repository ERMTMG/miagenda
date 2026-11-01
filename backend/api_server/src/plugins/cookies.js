import cookie from '@fastify/cookie';
import * as fast from 'fastify';
/**
 * Función que se encarga de hacer el _plugin_ de cookies disponible.
 * @param {fast.FastifyInstance} fastify 
 */
export default async function cookiePlugin(fastify) {
    await fastify.register(cookie);
}