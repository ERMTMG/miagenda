import * as fastify from 'fastify';
import mysql from 'mysql2/promise';

/**
 * Añade las rutas para funciones públicas genéricas.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function publicRoutes(fastify) {
    fastify.get('/status', async (_0, _1) => {
        return { status: 'running' };
    });

    fastify.get('/db', async (request, reply) => {
        /** @type {mysql.Pool} */ const db = request.server.db;
        return db.query('SELECT 1;').then((_) => {
            return { status: 'running' };
        }).catch((err) => {
            return reply.code(500).send({
                error: err
            });
        })

    })
}