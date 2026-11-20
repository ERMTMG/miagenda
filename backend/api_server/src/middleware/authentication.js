import * as fastify from 'fastify';
import mysql from 'mysql2/promise';
import { getDbPool } from '../db_pool.js';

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
        SELECT s.session_id, s.user_id
        FROM ma_sessions s LEFT JOIN ma_users u ON u.user_id = s.user_id
        WHERE s.session_id = ? 
        AND s.expiration_time > CURRENT_TIMESTAMP
        AND u.usable = 1;`, 
        [sessionId]
    );
        
    if(rows.length === 0) {
        return reply.code(401).send({
            error: 'Invalid session'
        });
    }
    
    /**
     * @type {{session_id: string, user_id: number}}
    */
    const session = rows[0];
    request.userId = session.user_id;
    request.sessionId = session.session_id;
}

/** 
 * Enumerado que determina los roles de usuario.
 * @enum {string} 
 */ 
export const UserRole = {
    STUDENT: 'student',
    PROFESSIONAL: 'professional',
    FAMILY_TUTOR: 'family-tutor',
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
 * @returns {(request: fastify.FastifyRequest, reply: fastify.FastifyReply) => void | fastify.FastifyReply} Devuelve una _función_ decoradora que comprueba específicamente para el rol dado. 
 */
export function requireRole(requiredRole) {
    /** @param {fastify.FastifyRequest} request @param {fastify.FastifyReply} reply */
    return async function(request, reply) {
        /** @type {number | undefined} */ const userId = request.userId;
        if(userId === undefined) {
            return reply.code(401).send({
                error: 'Authentication required'
            });
        }
        
        const db = getDbPool();
        const [rows, _] = await db.query(
            getRoleCheckerQuery(requiredRole), 
            [userId]
        );
        
        console.log(`userid: ${userId}`);

        if(rows.length === 0) {
            return reply.code(403).send({
                error: 'Wrong permissions'
            });
        } 
    }
}

/**
 * Decorador de la petición HTTP, que la restringe a usuarios registrados con cualquier rol de los especificados, rechazándola si no.
 * @param {UserRole[]} admittedRoles Array que contiene todos los roles válidos. 
 * @returns {(request: fastify.FastifyRequest, reply: fastify.FastifyReply) => void | fastify.FastifyReply} Devuelve una _función_ decoradora que comprueba específicamente para los roles dados. 
 */
export function requireRoleAnyOf(admittedRoles) {
    /** @param {fastify.FastifyRequest} request @param {fastify.FastifyReply} reply */
    return async function(request, reply) {
        /** @type {number | undefined} */ const userId = request.userId;
        if(userId === undefined) {
            return reply.code(401).send({
                error: 'Authentication required'
            });
        }

        const db = getDbPool();
        let anyRolesSucceded = false;

        for(const role of admittedRoles) {
            const [rows, _] = await db.query(
                getRoleCheckerQuery(role), 
                [userId]
            );
            if(rows.length !== 0) {
                anyRolesSucceded = true;
                break;
            }
        }

        if(!anyRolesSucceded) {
            return reply.code(403).send({
                error: 'Wrong permissions'
            });
        } 
    }
}