import fp from 'fastify-plugin';
import * as fast from 'fastify';
import { getDbPool } from '../db_pool.js';

/**
 * Función que se encarga de hacer disponible el _pool_ de conexiones a la base de datos desde la instancia de Fastify. 
 * @param {fast.FastifyInstance} fastify
 */
async function dbPlugin(fastify) {
    fastify.decorate('db', getDbPool());
    fastify.addHook('onClose', async () => {
        await pool.end();
    })
}

export default fp(dbPlugin);