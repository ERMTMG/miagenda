import * as fastify from 'fastify';
import { getUserImgsList } from '../../impl/user_management.js';
import { getClassesList, getLoginStudentsFromClass } from '../../impl/class_management.js';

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

    fastify.get('/classes/:className/users', { // GET /api/users, obtener lista reducida de usuarios para inicio de sesión accesible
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
        const usersCount = users.length;
        return { 
            users,
            page,
            pageSize,
            totalUsers: usersCount,
            totalPages: Math.ceil(usersCount / pageSize)
        };
    });
}