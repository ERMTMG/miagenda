import fp from 'fastify-plugin';
import * as fast from 'fastify';
import mysql from 'mysql2/promise'

/**
 * Función que se encarga de crear el _pool_ de conexiones a la base de datos y hacerlo disponible
 * @param {fast.FastifyInstance} fastify
 */
async function dbPlugin(fastify) {
    const databaseUrl = process.env.DATABASE_URL;
    const MAX_CONNECTIONS = 10;

    if(databaseUrl === undefined) {
        fastify.log.fatal("No se ha encontrado URL de conexión a la base de datos en el .env");
        process.exit(1);
    }

    const pool = mysql.createPool({
        uri: databaseUrl,
        
        waitForConnections: true,
        connectionLimit: MAX_CONNECTIONS,
        queueLimit: 0
    });

    fastify.decorate('db', pool);
    fastify.addHook('onClose', async () => {
        await pool.end();
    })
}

export default fp(dbPlugin);