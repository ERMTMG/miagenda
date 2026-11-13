import { error } from "node:console";
import { addClassMember, createClass, getClassCount, getClassesList, getClassMemberList, removeClass, removeClassMember, setClassData } from "../../impl/class_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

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
        const classCreated = await createClass(className, pictogramId, classGrade);
        if(classCreated) {
            return { className };
        } else {
            return reply.code(400).send({ 
                error: 'Class name already exists' 
            });
        }
    });

    fastify.get('/classes', {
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
                    }
                }
            }
        }
    }, async (request, _) => { // GET /api/admin/clases, obtener lista de clases
        /** @type {{ page: number, pageSize: number }} */ 
        const { page: pageNumber, pageSize } = request.query;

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

    fastify.put('/classes/:className', { // PUT /api/admin/classes/{className}, modificar pictograma de clases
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
                required: [],
                additionalProperties: false,
                properties: {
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
    }, async (request, _) => {
        /** @type {string} */ const className = request.params.className;
        /** @type {{ pictogramId?: string, classGrade?: string? }} */
        const { pictogramId, classGrade } = request.body;
        const modified = await setClassData(className, pictogramId, classGrade);
        return { modified };
    });

    fastify.delete('/classes/:className', {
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
        const result = await removeClass(className);
        return { removed: result };
    })

    fastify.get('/classes/:className/members', { // GET /api/admin/classes/{className}/members, obtener la lista de miembros de una clase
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

    fastify.post('/classes/:className/members', { // POST /api/admin/classes/{className}/members, añade un miembro nuevo a una clase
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
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const result = await addClassMember(className, userId);
        if(result === 'invalid') {
            reply.code(400).send({
                error: 'Invalid user (no such user or wrong role)'
            });
        } else {
            return { added: result };
        }
    })

    fastify.delete('/classes/:className/members/:memberId', { // DELETE /api/admin/classes/{className}/members, elimina un miembro de una clase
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
            return reply.code(400).send({
                error: 'Invalid user ID'
            });
        }
        const removed = await removeClassMember(className, memberId);
        return { result: removed };
    })
}