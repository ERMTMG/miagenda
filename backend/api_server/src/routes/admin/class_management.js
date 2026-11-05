import { error } from "node:console";
import { addClassMember, createClass, getClassCount, getClassesList, getClassMemberList, removeClassMember, setClassPictogram } from "../../impl/class_management.js";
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

    fastify.put('/classes/:className', {
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    }
                }
            },
            body: {
                type: 'object',
                required: ['pictogramId'],
                additionalProperties: false,
                properties: {
                    pictogramId: {
                        type: 'string',
                        maxLength: 255,
                    }
                }
            }
        }
    }, async (request, _) => {
        /** @type {string} */ const className = request.params.className;
        /** @type {{pictogramId: string}} */
        const { pictogramId } = request.body;
        const modified = await setClassPictogram(className, pictogramId);
        return { modified };
    });

    fastify.get('/classes/:className/members', {
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    }
                }
            }
        }
    }, async (request, _) => {
        /** @type {string} */ const className = request.params.className;
        const classMemberIds = await getClassMemberList(className);
        return {
            userIds: classMemberIds
        };
    })

    fastify.post('/classes/:className/members', {
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    }
                }
            },
            body: {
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
        /** @type {string} */ const className = request.params.className;
        /** @type {{ userId: number }} */ const { userId } = request.body;
        if(Number.isNaN(userId)) {
            reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        console.log(`Adding user #${userId} to class "${className}"`);
        const result = await addClassMember(className, userId);
        if(result === 'invalid') {
            reply.code(400).send({
                error: 'Invalid user (no such user or wrong role)'
            });
        } else {
            return { added: result };
        }
    })

    fastify.delete('/classes/:className/members/:memberId', {
        schema: {
            params: {
                type: 'object',
                required: ['className', 'memberId'],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    },
                    memberId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {string} */ const className = request.params.className;
        const memberId = Number(request.params.memberId);
        if(Number.isNaN(memberId)) {
            reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const removed = await removeClassMember(className, memberId);
        return { result: removed };
    })
}