import { getClassMemberList } from "../../impl/class_management.js";
import { getUserById } from "../../impl/user_management.js";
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

        const isMember = classMembers.some((member) => {
            const memberId = (member !== null && typeof member === 'object')
                ? (member.id ?? member.userId ?? member.user_id)
                : member;
            return Number(memberId) === Number(profId);
        });

        if (!isMember) {
            return reply.code(400).send({
                error: 'User is not in class'
            });
        }

        const users = [];
        for (const member of classMembers) {
            const memberId = (member !== null && typeof member === 'object')
                ? Number(member.id ?? member.userId ?? member.user_id)
                : Number(member);
            if (!memberId || memberId === Number(profId)) continue;

            const user = await getUserById(memberId);
            if (user && user.role === UserRole.STUDENT && user.usable) {
                users.push(user);
            }
        }

        return { users };
    });
}