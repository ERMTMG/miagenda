import mysql from 'mysql2/promise';

const databaseUrl = process.env.DATABASE_URL;
const MAX_CONNECTIONS = 10;

if(databaseUrl === undefined) {
    fastify.log.fatal("No se ha encontrado URL de conexión a la base de datos en el .env");
    process.exit(1);
}

const privDbPool = (() => {
    if(databaseUrl === undefined) {
        console.error("No se ha encontrado URL para la base de datos en el archivo `.env`.");
        process.exit(1);
    }

    return mysql.createPool({
        uri: databaseUrl,
        
        waitForConnections: true,
        connectionLimit: MAX_CONNECTIONS,
        queueLimit: 0
    })
})()

/**
 * Proporciona acceso al _pool_ de conexiones de la base de datos. Devuelve el mismo objeto que el campo `db` en la instancia de la aplicación.
 * @returns {mysql.Pool}
 */
export function getDbPool() {
    return privDbPool;
}