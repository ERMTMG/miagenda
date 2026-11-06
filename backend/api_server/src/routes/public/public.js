import * as fastify from 'fastify';
import mysql from 'mysql2/promise';

/**
 * Añade las rutas públicas de la API para funciones genéricas de comprobación de estado.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function publicRoutes(fastify) {
    fastify.get('/status', async (_0, _1) => { // GET /api/status, _ping_ normal
        return { status: 'running' };
    });

    fastify.get('/db', async (request, reply) => { // GET /api/db, comprobación de la base de datos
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