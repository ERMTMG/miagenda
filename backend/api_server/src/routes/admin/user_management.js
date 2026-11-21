import { error } from "node:console";
import { createNewUser, getUserCount, getUserList, deleteUser, addManagedStudentToTutor, removeManagedStudentFromTutor, setUserData, addStudentDietRestriction, removeStudentDietRestriction, getAllDietRestrictions, getUserById, getUserRole, resetUserPassword, getUserBasicList} from "../../impl/user_management.js";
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
 * Tipo de dato que proporciona modos para ordenar la lista de usuarios
 * @typedef { 'default' | 'username' | 'role' } UserOrderMode
 */
export let UserOrderMode = {};
/**
 * Tipo de dato que proporciona modos para filtrar la lista de usuarios
 * @typedef { 'none' | 'usable' | 'notusable' | 'student' | 'professional' | 'family-tutor' | 'administrator' | 'name' } UserFilterMode
 */
export let UserFilterMode = {};


/**
 * Define las rutas de la API para la gestión de usuarios. PREFIJO: /api/admin
 * @param {fastify.FastifyInstance} fastify
 */
export default async function adminUserManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    fastify.get('/users', { // GET /api/admin/users, obtener lista paginada de usuarios
        schema: {
            querystring: {
                type: 'object',
                required: [],
                properties: {
                    page: {
                        type: 'integer',
                        minimum: 1,
                        default: 1,
                    },
                    pageSize: {
                        type: 'integer',
                        minimum: 1,
                        maximum: 128,
                        default: 32,
                    },
                    order: {
                        type: 'string',
                        enum: ['default', 'username', 'role'],
                        default: 'default'
                    },
                    filter: {
                        type: 'string',
                        enum: ['none', 'usable', 'notusable', 'student', 'professional', 'family-tutor', 'administrator', 'name'],
                        default: 'none'
                    },
                    filterTerm: {
                        type: 'string',
                    }
                }
            }
        }
    }, async (request, _) => { 
        const DEFAULT_PAGE_SIZE = 32;
        const MAX_PAGE_SIZE = 128;

        /** 
         * @type {{
         *  page: number,
         *  pageSize: number,
         *  order: UserOrderMode,
         *  filter: UserFilterMode,
         *  filterTerm?: string
         * }} 
         * */ const { page: pageNumber, pageSize, order, filter, filterTerm } = request.query;
        const users = await getUserList(pageNumber, pageSize, order, filter, filterTerm);
        const userCount = await getUserCount(filter, filterTerm);
        const totalPages = Math.ceil(userCount / pageSize);

        return {
            users,
            page: pageNumber,
            pageSize: pageSize,
            totalUsers: userCount,
            totalPages
        }
    });

    fastify.get('/users/lite', async (_1, _2) => { // GET /api/admin/users/lite, obtener lista de usuarios con menos información para autocomplete
        const users = await getUserBasicList();
        return { users };
    });

    fastify.post('/users', { // POST /api/admin/users, añadir nuevo usuario
        schema: {
            body: {
                type: 'object',
                required: ['username', 'userImgBlob', 'userRole'],
                additionalProperties: false,
                properties: {
                    username: {
                        type: 'string', 
                        minLength: 4,
                        maxLength: 64,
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

    fastify.put('/users/:userId', { // PUT /api/admin/users/{userId}, modificar datos de usuario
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
            },
            body: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    username: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    },
                    userImgBlob: {
                        type: 'string',
                        contentEncoding: 'base64',
                        nullable: true
                    },
                    autonomyPermission: {
                        type: 'boolean',
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.params.userId;
        /** 
         * @type {{ 
            * username: string | undefined, 
            * userImgBlob: string | null | undefined, 
            * autonomyPermission: boolean | undefined
         * }} */ const { username, userImgBlob: userImgBlobStr, autonomyPermission } = request.body;
        const userImgBlob = (typeof userImgBlobStr === 'string') ? Buffer.from(userImgBlobStr, 'base64') : userImgBlobStr
        const result = await setUserData(userId, username, userImgBlob, autonomyPermission);
        if(result === 'invalid') {
            return reply.code(400).send({
                error: 'Setting autonomy permission: User ID does not correspond to student'
            });
        } 
        return { modified: result }
    })

    fastify.delete('/users/:userId', { // DELETE /api/admin/users/{userId}, dar de baja usuario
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
    }, async (request, reply) => { // DELETE /users/:userId, alternar estado usuario
        /** @type {number} */ const userId = Number(request.params.userId);
        if(isNaN(userId)) {
            return reply.status(400).send({ 
                error: 'Invalid user ID' 
            });
        }
        
        // Llamamos a la función y recogemos el nuevo estado
        const newState = await deleteUser(userId);
        
        if (newState === null) {
            return reply.status(404).send({ 
                error: 'User not found or update failed' 
            });
        }
        
        // Devolvemos success y el nuevo valor de 'usable' (1 o 0)
        return { 
            result: true, 
            usable: newState 
        };
    })

    fastify.post('/users/:userId/managedStudents', { // POST /api/admin/users/{userId}/managedStudents, añadir nuevo alumno gestionado por tutor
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

    fastify.delete('/users/:userId/managedStudents/:managedStudentId', { // DELETE /api/admin/users/{userId}/managedStudents/{managedStudentId}, eliminar gestión tutor-alumno existente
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

    fastify.post('/users/:userId/dietRestrictions', { // POST /api/admin/users/{userId}/dietRestrictions, añadir nueva restricción dietética a alumno
        schema: {
            body: {
                type: 'object',
                required: ['restriction'],
                additionalProperties: false,
                properties: {
                    restriction: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 128,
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
        /** @type {number} */ const studentId = request.params.userId;
        /** @type {{ restriction: string }} */ const { restriction } = request.body;
        if(Number.isNaN(studentId)) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const result = await addStudentDietRestriction(studentId, restriction);
        if(result === 'invalid') {
            return reply.code(400).send({
                error: 'User ID does not correspond to student'
            });
        }

        return { added: result };
    });

    fastify.delete('/users/:userId/dietRestrictions/:restriction', { // DELETE /api/admin/users/:userId/dietRestrictions/:restriction, eliminar restricción dietética de alumno
        schema: {
            params: {
                type: 'object',
                required: ['userId', 'restriction'],
                additionalProperties: false,
                properties: {
                    userId: {
                        type: 'integer',
                        minimum: 1
                    },
                    restriction: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 128
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {{ userId: number, restriction: string }} */ const { userId: studentId, restriction } = request.params;
        if(Number.isNaN(studentId)) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const result = await removeStudentDietRestriction(studentId, restriction);
        if(result === 'invalid') {
            return reply.code(400).send({
                error: 'User ID does not correspond to student'
            });
        }
        return { removed: result };
    });

    fastify.get('/dietRestrictions', async (request, reply) => { // GET /api/admin/dietRestrictions, obtener lista de restricciones dietéticas registradas (usadas para autocomplete al añadir una)
        const restrictionsList = await getAllDietRestrictions();
        return { allRestrictions: restrictionsList };
    })

    fastify.get('/users/:userId', { // GET /api/admin/users/{userId}, obtener detalles de un usuario concreto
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
    }, async (request, reply) => {
        /** @type {number} */ const userId = Number(request.params.userId);
        
        if (isNaN(userId)) {
            return reply.status(400).send({ 
                error: 'Invalid user ID' 
            });
        }

        const user = await getUserById(userId);
        
        if (!user) {
            return reply.status(404).send({ 
                error: 'User not found' 
            });
        }

        return user;
    });

    fastify.post('/users/:userId/password/reset', { // POST /api/admin/users/{userId}/password/reset, resetear contraseña de usuario
        schema: {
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
        /** @type {number} */ const userId = request.params.userId;
        if(Number.isNaN(userId)) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const userRole = await getUserRole(userId);
        if(userRole === UserRole.ADMINISTRATOR || userRole === null) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const result = await resetUserPassword(userId);
        if(!result) {
            return reply.code(500).send({
                error: 'Unexpected error when resetting password: password not updated'
            });
        } else {
            return { success: true };
        }
    })
}