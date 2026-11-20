import { error } from "node:console";
import { addClassMember, createClass, getClassCount, getClassesList, getClassMemberList, removeClass, removeClassMember, setClassData } from "../../impl/class_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * Tipo de dato que proporciona modos para ordenar la lista de clases
 * @typedef { 'default' | 'name' | 'grade' } ClassOrderMode
 */
export let ClassOrderMode = {};
/**
 * Tipo de dato que proporciona modos para filtrar la lista de clases
 * @typedef { 'none' | 'name' | 'grade' } ClassFilterMode
 */
export let ClassFilterMode = {};

/** 
 * Define las rutas de la API para gestión de clases. PREFIJO: /api/admin
 * @param {fastify.FastifyInstance} fastify  
 * */
export default async function adminClassManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));
    
    fastify.post('/classes', { // POST /api/admin/classes, añadir clase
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
                    },
                    classGrade: {
                        type: 'string',
                        maxLength: 32,
                        nullable: true
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {{ className: string, pictogramId: string, classGrade: string? }} */
        const { className, pictogramId, classGrade } = request.body;
        const classId = await createClass(className, pictogramId, classGrade);
        return { classId };
    });

    fastify.get('/classes', { // GET /api/admin/clases, obtener lista de clases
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
                        minimum: 16,
                        maximum: 128,
                        default: 32,
                    },
                    order: {
                        type: 'string',
                        enum: ['default', 'name', 'grade'],
                        default: 'default'
                    },
                    filter: {
                        type: 'string',
                        enum: ['name', 'grade', 'none'],
                        default: 'none',
                    },
                    filterTerm: {
                        type: 'string'
                    }
                }
            }
        }
    }, async (request, _) => { 
        /** @type {{ page: number, pageSize: number, order: UserOrderMode, filter: UserFilterMode, filterTerm?: string }} */ 
        const { page: pageNumber, pageSize, order, filter, filterTerm } = request.query;

        const classes = await getClassesList(pageNumber, pageSize, order, filter, filterTerm);
        const classCount = await getClassCount(filter, filterTerm);
        const totalPages = Math.ceil(classCount / pageSize);
        
        return {
            classes,
            page: pageNumber,
            pageSize: pageSize,
            totalClasses: classCount,
            totalPages
        }
    });

    fastify.put('/classes/:classId', { // PUT /api/admin/classes/{classId}, modificar datos de clases
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            },
            body: {
                type: 'object',
                required: [],
                additionalProperties: false,
                properties: {
                    className: {
                        type: 'string',
                        maxLength: 64,
                    },
                    pictogramId: {
                        type: 'string',
                        maxLength: 255,
                    },
                    classGrade: {
                        type: 'string',
                        maxLength: 32,
                        nullable: true
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const classId = request.params.classId;
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        /** @type {{ className?: string, pictogramId?: string, classGrade?: string? }} */
        const { className, pictogramId, classGrade } = request.body;
        const modified = await setClassData(classId, className, pictogramId, classGrade);
        return { modified };
    });

    fastify.delete('/classes/:classId', { // DELETE /api/admin/classes/{classId}, eliminar clase
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {string} */ const classId = request.params.classId;
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        const result = await removeClass(classId);
        return { removed: result };
    })

    fastify.get('/classes/:classId/members', { // GET /api/admin/classes/{classId}/members, obtener la lista de miembros de una clase
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {string} */ const classId = request.params.classId;
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        const classMemberIds = await getClassMemberList(classId);
        return {
            userIds: classMemberIds
        };
    })

    fastify.post('/classes/:classId/members', { // POST /api/admin/classes/{classId}/members, añade un miembro nuevo a una clase
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1,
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
        /** @type {number} */ const classId = request.params.classId;
        /** @type {{ userId: number }} */ const { userId } = request.body;
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        if(Number.isNaN(userId)) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const result = await addClassMember(classId, userId);
        if(result === 'invalid') {
            reply.code(400).send({
                error: 'Invalid user (no such user or wrong role)'
            });
        } else {
            return { added: result };
        }
    })

    fastify.delete('/classes/:classId/members/:memberId', { // DELETE /api/admin/classes/{classId}/members/{memberId}, elimina un miembro de una clase
        schema: {
            params: {
                type: 'object',
                required: ['classId', 'memberId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1,
                    },
                    memberId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const classId = request.params.classId;
        const memberId = Number(request.params.memberId);
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        if(Number.isNaN(memberId)) {
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const removed = await removeClassMember(classId, memberId);
        return { result: removed };
    })
}