import { createNewUser, getUserCount, getUserList, deleteUser, addManagedStudentToTutor, removeManagedStudentFromTutor } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * Tipo de dato que recoge la estructura del JSON de cuerpo para crear un nuevo usuario.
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
 * Define las rutas de la API para la gestión de usuarios. PREFIJO: /api/admin
 * @param {fastify.FastifyInstance} fastify
 */
export default async function adminUserManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    fastify.get('/users', async (request, _) => { // GET /users, obtener lista paginada de usuarios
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

    fastify.post('/users', { // POST /users, añadir nuevo usuario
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

    fastify.delete('/users/:userId', { // DELETE /users/{userId}, dar de baja usuario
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
            return reply.status(400).send({ 
                error: 'Invalid user ID' 
            });
        }
        const success = await deleteUser(userId);
        return { result: success };
    })

    fastify.post('/users/:userId/managedStudents', { // POST /users/{userId}/managedStudents, añadir nuevo alumno gestionado por tutor
        schema: {
            body: {
                type: 'object',
                required: ['managedStudentId'],
                additionalProperties: false,
                properties: {
                    managedStudentId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
            params: {
                type: 'object',
                required: ['userId'],
                additionalProperties: false,
                properties: {
                    userId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.params.userId;
        /** @type {{ managedStudentId: number }} */ const { managedStudentId } = request.body;
        if(Number.isNaN(tutorId) || Number.isNaN(managedStudentId)) {
            return reply.code(400).send({
                error: 'Invalid user IDs'
            });
        }
        const result = await addManagedStudentToTutor(tutorId, managedStudentId);
        if(result === 'invalid-student') {
            return reply.code(400).send({
                error: 'Student ID does not correspond to student'
            });
        } else if(result === 'invalid-tutor') {
            return reply.code(400).send({
                error: 'Tutor ID does not correspond to tutor (professional or family)'
            });
        }
        return { added: result };
    });

    fastify.delete('/users/:userId/managedStudents/:managedStudentId', { // DELETE /users/{userId}/managedStudents/{managedStudentId}, eliminar gestión tutor-alumno existente
        schema: {
            params: {
                type: 'object',
                required: ['userId', 'managedStudentId'],
                additionalProperties: false,
                properties: {
                    userId: {
                        type: 'integer',
                        minimum: 1
                    },
                    managedStudentId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {{ tutorId: number, managedStudentId: number }} */ const { userId: tutorId, managedStudentId } = request.params;
        if(Number.isNaN(tutorId) || Number.isNaN(managedStudentId)) {
            return reply.code(400).send({
                error: 'Invalid user IDs'
            });
        }
        const result = await removeManagedStudentFromTutor(tutorId, managedStudentId);
        if(result === 'invalid-student') {
            return reply.code(400).send({
                error: 'Student ID does not correspond to student'
            });
        } else if(result === 'invalid-tutor') {
            return reply.code(400).send({
                error: 'Tutor ID does not correspond to tutor (professional or family)'
            });
        }
        return { removed: result };
    });
}