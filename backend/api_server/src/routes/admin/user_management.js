import { createNewUser, getUserCount, getUserList, deleteUser } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * @typedef {{
         *  username: string,
         *  userImgBlob: string | null, // creo que esto es el blob 
         *  userRole: 'student' | 'professional' | 'family-tutor',
         *  autonomyPermission: boolean | undefined,
         *  dietaryRestrictions: string[] | undefined,
         *  monitoredStudentId: int[] | undefined
 * }} UserCreationData
 */
export let UserCreationData = {};

/**
 * @param {fastify.FastifyInstance} fastify
 */
export default async function adminUserManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    fastify.get('/users', async (request, _) => { // GET /users, lista usuarios
        const DEFAULT_PAGE_SIZE = 32;
        const MAX_PAGE_SIZE = 128;

        /** @type {string | undefined} */ let pageNumberRaw = request.query.page;
        let pageNumber = Math.round(Number(pageNumberRaw) || 1);
        pageNumber = Math.max(1, pageNumber);

        /** @type {string | undefined} */ let pageSizeRaw = request.query.pageSize;
        let pageSize = Math.round(Number(pageSizeRaw) || DEFAULT_PAGE_SIZE);
        pageSize = Math.min(pageSize, MAX_PAGE_SIZE);

        const users = await getUserList(pageNumber, pageSize);
        const userCount = await getUserCount();
        const totalPages = Math.ceil(userCount / pageSize);

        return {
            users,
            page: pageNumber,
            pageSize: pageSize,
            totalUsers: userCount,
            totalPages
        }
    });

    fastify.post('/users', {
        schema: {
            body: {
                type: 'object',
                required: ['username', 'userImgBlob', 'userRole'],
                additionalProperties: false,
                properties: {
                    username: {
                        type: 'string', 
                    },
                    userImgBlob: {
                        type: 'string',
                        contentEncoding: 'base64',
                    }, 
                    userRole: {
                        type: 'string',
                        enum: ['student', 'professional', 'family-tutor'],
                    },
                    autonomyPermission: {
                        type: 'boolean',
                    },
                    dietaryRestrictions: {
                        type: 'array',
                        items: { type: 'string' }
                    },
                    monitoredStudentIds: {
                        type: 'array',
                        items: { type: 'number' }
                    }
                }
            }
        }
    },
    async (request, _) => { // POST /users, añadir usuario
        /** 
         * @type {UserCreationData} */ 
        const userData = request.body;
        const createdUserId = await createNewUser(userData);
        return {
            userId: createdUserId
        };
    })

    fastify.delete('/users/:userId', {
        schema: {
            params: {
                type: 'object',
                required: ['userId'],
                properties: {
                    userId: { 
                        type: 'integer',
                        minimum: 1
                    }
                },
                additionalProperties: false
            }
        }
    }, async (request, reply) => { // DELETE /users/:userId, eliminar usuario
        /** @type {number} */ const userId = Number(request.params.userId);
        if(isNaN(userId)) {
            reply.status(400).send({ error: 'Invalid user ID' });
            return;
        }
        const success = await deleteUser(userId);
        return { result: success };
    })
}