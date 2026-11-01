import * as fastify from 'fastify';
import mysql from 'mysql2/promise';

/**
 * Decorador de las peticiones HTTP que comprueba la autenticación, mirando si hay una _cookie_ de sesión y asignándola a su usuario en ese caso.
 * @param {fastify.FastifyRequest} request 
 * @param {fastify.FastifyReply} reply 
 */
export async function authenticate(request, reply) {
    const sessionId = request.cookies.sessionId;
    if(!sessionId) {
        return reply.code(401).send({
            error: 'Authentication required'
        });
    }
    
    /** @type {mysql.Pool} */ const db = request.server.db;
    const [rows, _] = await db.execute(`
        SELECT s.session_id, CONVERT(s.user_id, CHAR) AS user_id
        FROM ma_sessions s
        WHERE s.session_id = ? AND s.expiration_time > CURRENT_TIMESTAMP;
        `, [sessionId]); // Nota: Se transforma el user_id a un string porque los números en JS son todos floats
    
    if(rows.length === 0) {
        return reply.code(401).send({
            error: 'Invalid session'
        });
    }

    /**
     * @type {{session_id: string, user_id: string}}
     */
    const session = rows[0];
    request.userId = session.user_id;
    request.sessionId = session.session_id;
}

/** @enum {string} */ export const UserRole = {
    STUDENT: 'student',
    PROFESSIONAL: 'professional',
    FAMILY_TUTOR: 'family tutor',
    ADMINISTRATOR: 'administrator',
};

/**
 * Asigna a cada rol la consulta necesaria para comprobar si un identificador de usuario pertenece a dicho rol. 
 * @param {UserRole} role 
 */
function getRoleCheckerQuery(role) {
    switch(role) {
      case UserRole.STUDENT: 
        return `SELECT s.user_id FROM ma_students s WHERE s.user_id = ?;`;
      case UserRole.PROFESSIONAL: 
        return `SELECT p.user_id FROM ma_professionals p WHERE p.user_id = ?;`;
      case UserRole.FAMILY_TUTOR: 
        return `SELECT t.user_id FROM ma_family_tutors t WHERE t.user_id = ?;`;
      case UserRole.ADMINISTRATOR: 
        return `SELECT a.user_id FROM ma_admins a WHERE a.user_id = ?;`;
      default: 
        process.exit(1); // TODO: error, esto no debería pasar
    }
}

/** 
 * Decorador de la petición HTTP, que la restringe a usuarios registrados con un rol específico, rechazándola si no.
 * @param {UserRole} requiredRole 
 */
export function requireRole(requiredRole) {
    /** @param {fastify.FastifyRequest} request @param {fastify.FastifyReply} reply */
    return async function(request, reply) {
        /** @type {string | undefined} */ const userId = request.userId;
        if(userId === undefined) {
            return reply.code(401).send({
                error: 'Authentication required'
            });
        }
        
        /** @type {mysql.Pool} */ const db = request.server.db;
        const [rows, _] = db.execute(
            getRoleCheckerQuery(requiredRole), 
            [Number(userId)]
        );

        if(rows.length === 0) {
            return reply.code(403).send({
                error: 'Wrong permissions'
            });
        } 
    }
}