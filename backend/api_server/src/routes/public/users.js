import * as fastify from 'fastify';
import mysql from 'mysql2/promise';
import { getUserImgsList } from '../../impl/user_management';

/**
 * Añade las rutas públicas de la API para funciones genéricas de comprobación de estado.
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function publicUserRoutes(fastify) {
    fastify.get('users', {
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
        const [users, count] = await getUserImgsList(page, pageSize);
        return { 
            users,
            page,
            pageSize,
            totalUsers: count,
            totalPages: Math.ceil(count / pageSize)
        };
    });
}