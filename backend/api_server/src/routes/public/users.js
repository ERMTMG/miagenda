import * as fastify from 'fastify';
import { getUserImgsList } from '../../impl/user_management.js';
import { getClassesList, getLoginStudentsFromClass, getLoginUngroupedStudents } from '../../impl/class_management.js';

/**
 * Añade las rutas públicas de la API para funciones auxiliares para inicio de sesión accesible.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function publicUserRoutes(fastify) {
    fastify.get('/classes', { // GET /api/classes, obtener lista de clases para inicio de sesión accesible
        schema: {
            querystring: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    page: {
                        type: 'integer',
                        minimum: 1,
                        default: 1
                    },
                    pageSize: {
                        type: 'integer',
                        minimum: 8,
                        default: 20,
                        maximum: 64
                    }
                }
            }
        },
    }, async (request, _) => {
        /** @type {{ page: number, pageSize: number }} */
        const { page, pageSize } = request.query;
        const classes = await getClassesList(page, pageSize, 'default', 'none');
        const classesCount = classes.length;
        return { 
            classes,
            page,
            pageSize,
            totalClasses: classesCount,
            totalPages: Math.ceil(classesCount / pageSize)
        };
    });

    fastify.get('/classes/:classId/users', { // GET /api/classes/:classId/users, obtener la lista de usuarios de una clase.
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
        },
    }, async (request, _) => {
        /** @type {number} */ const classId = request.params.classId;
        const users = await getLoginStudentsFromClass(classId);
        return { 
            users,
            totalUsers: users.length,
        };
    });

    fastify.get('/users/ungrouped', { // GET /api/users/ungrouped, obtiene la lista de usuarios que no están en ninguna clase.
        schema: {
            querystring: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    page: {
                        type: 'integer',
                        minimum: 1,
                        default: 1
                    },
                    pageSize: {
                        type: 'integer',
                        minimum: 4,
                        default: 9,
                        maximum: 24
                    }
                }
            }
        }
    }, async (request, _) => {
        /** @type {{ page: number, pageSize: number }} */
        const { page, pageSize } = request.query;
        const users = await getLoginUngroupedStudents(page, pageSize);
        const userCount = users.length;
        return {
            users,
            page,
            pageSize,
            totalUsers: userCount,
            totalPages: Math.ceil(totalUsers / pageSize)
        };
    });
}