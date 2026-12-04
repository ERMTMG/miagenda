import { getClassMemberList } from "../../impl/class_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * Define las rutas de la API para la gestión de clases por parte de profesionales. PREFIJO: /api/professional
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function professionalClassRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.PROFESSIONAL));

    fastify.get('/classes/:classId/members', { // GET /api/professional/classes/:classId/members, obtener lista de alumnos de una clase.
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => { 
        /** @type {number} */ const profId = request.userId;
        /** @type {number} */ const classId = request.params.classId;
        const classMembers = await getClassMemberList(classId);
        if(classMembers.find(profId) === undefined) {
            return reply.code(400).send({
                error: 'User is not in class'
            });
        }
        return { classMembers };
    });
}