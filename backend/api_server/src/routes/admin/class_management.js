import { createClass, getClassCount, getClassesList } from "../../impl/class_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/** 
 * @param {fastify.FastifyInstance} fastify  
 * */
export default async function adminClassManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    
    fastify.post('/classes', {
        schema: {
            body: {
                type: 'object',
                required: ['className', 'pictogramId'],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    },
                    pictogramId: {
                        type: 'string',
                        maxLength: 255,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {{ className: string, pictogramId: string }} */
        const { className, pictogramId } = request.body;
        const classCreated = await createClass(className, pictogramId);
        if(classCreated) {
            return { className };
        } else {
            reply.code(400).send({ error: 'Class name already exists' });
        }
    });

    fastify.get('/classes', async (request, _) => {
        const DEFAULT_PAGE_SIZE = 16;
        const MAX_PAGE_SIZE = 128;
        
        /** @type {string | undefined} */ const pageNumberRaw = request.query.page;
        let pageNumber = Math.round(Number(pageNumberRaw) || 1);
        pageNumber = Math.max(1, pageNumber);

        /** @type {string | undefined} */ const pageSizeRaw = request.query.pageSize;
        let pageSize = Math.round(Number(pageSizeRaw) || DEFAULT_PAGE_SIZE);
        pageSize = Math.min(pageSize, MAX_PAGE_SIZE);

        const classes = await getClassesList(pageNumber, pageSize);
        const classCount = await getClassCount();
        const totalPages = Math.ceil(classCount / pageSize);
        
        return {
            classes,
            page: pageNumber,
            pageSize: pageSize,
            totalClasses: classCount,
            totalPages
        }
    });
}