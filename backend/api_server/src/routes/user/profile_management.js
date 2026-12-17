import { invalidateSession } from "../../impl/login.js";
import { setUserPassword } from "../../impl/profile_management.js";
import { getUserById, getUserPfp } from "../../impl/user_management.js";
import { authenticate } from "../../middleware/authentication.js";
import cookie from '@fastify/cookie';
import * as fastify from 'fastify';

/**
 * Define las rutas de la API para la gestión del perfil del usuario. PREFIJO: /api/user
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function userProfileManagementRoutes(fastify) {
    fastify.addHook('preHandler', authenticate); // No requiere rol, solo usuario autenticado

    fastify.get('/profile', async (request, reply) => { // GET /api/user/profile, obtiene los detalles del perfil propio, dependiendo del usuario
        /** @type {number} */ const userId = request.userId;
        /** 
         * @type {{
         *  id: number,
         *  username: string,
         *  imageBinary: string,
         *  usable: 0 | 1,
         *  role: 'student' | 'professional' | 'family-tutor' | 'administrator',
         *  autonomyPermission: 0 | 1 | undefined,
         *  dietaryRestrictions: string[] | undefined,
         *  monitoredStudents: number[] | undefined
         * } | null}
         * */ const userData = await getUserById(userId);
        if(userData === null) {
            return reply.code(500).send({
                error: 'Unexpected error when getting user data'
            });
        }
        const { id, usable, ...filteredUserData } = userData;
        return filteredUserData;
    });

    fastify.post('/password', { // POST /api/user/password, cambia la constraseña del usuario
        schema: {
            body: {
                type: 'object',
                required: ['oldPassword', 'newPassword'],
                additionalProperties: false,
                properties: {
                    oldPassword: {
                        type: 'string',
                        minLength: 8
                    },
                    newPassword: {
                        type: 'string',
                        minLength: 8
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {{ oldPassword: string, newPassword: string }} */ 
        const { oldPassword, newPassword } = request.body;
        const result = await setUserPassword(userId, oldPassword, newPassword);
        return {
            success: result
        };
    });

    fastify.get('/profilePicture', async (request, _) => { // GET /api/user/profilePicture, obtener la imagen de perfil del usuario
        /** @type {number} */ const userId = request.userId;
        const imgBlob = await getUserPfp(userId);
        return { imgBlob };
    });

    fastify.post('/logout', {}, async (request, reply) => { // POST /api/user/logout, cerrar la sesión del usuario
        const sessionId = request.sessionId;
        const result = await invalidateSession(sessionId);
        reply.setCookie('sessionId', 'expired', {
            expires: new Date(), // Poner el tiempo de expiración en este instante hace que la cookie se borre
            httpOnly: true,
            secure: true,
            sameSite: 'lax',
            path: '/',
        }).send({ 
            success: result 
        });
    });
}