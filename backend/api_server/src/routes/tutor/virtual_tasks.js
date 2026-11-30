import { getClassMemberList } from "../../impl/class_management.js";
import { checkTutorManagement } from "../../impl/tutor_management.js";
import { createNewVirtualTask, getVirtualTasksList } from "../../impl/virtual_tasks.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * @typedef {{
 *  title: string,
 *  thumbnail: Buffer?,
 *  beginTime: string,
 *  duration: string,
 *  weekdays: string,
 * }} VirtualTaskCreationData
 */
export let VirtualTaskCreationData = {};

/**
 * Define las rutas de la API para la gestión de tareas por parte de tutores (profesionales o familiares). PREFIJO: /api/tutor
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function tutorVirtualTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.get('/managedStudents/:studentId/virtualTasks', { 
        schema: {
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const studentId = request.params.studentId;
        const [managementCheck] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        const virtualTasks = await getVirtualTasksList(tutorId, 'student', studentId);
        return {
            total: virtualTasks.length,
            tasks: virtualTasks
        };
    });

    fastify.get('/classes/:classId/virtualTasks', { 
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
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const classId = request.params.classId;
        const classMembers = await getClassMemberList(classId);
        if(classMembers.find(tutorId) === undefined) {
            return reply.error(400).send({
                error: 'Not in class'
            });
        }
        const virtualTasks = await getVirtualTasksList(tutorId, 'class', classId);
        return {
            total: virtualTasks.length,
            tasks: virtualTasks
        };
    });

    fastify.post('/managedStudents/:studentId/virtualTasks', {
        schema: {
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1,
                    }
                }
            },
            body: {
                type: 'object',
                required: ['title', 'thumbnail', 'beginTime', 'duration', 'weekdays'],
                additionalProperties: false,
                properties: {
                    title: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255,
                    },
                    thumbnail: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    beginDateTime: {
                        type: 'string',
                        format: 'date-time',
                    },
                    duration: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                    weekdays: {
                        type: 'string',
                        pattern: '^[LMXJVSD](,[LMXJVSD])*$'
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const studentId = request.params.studentId;
        const [managementCheck] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        /** @type {{ title: string, thumbnail: string?, beginTime: string, duration: string, weekdays: string }} */ 
        const { thumbnail: thumbnailRaw, ...otherTaskCreationData } = request.body;
        const thumbnail = (thumbnailRaw === null) ? null : Buffer.from(thumbnailRaw, 'base64');
        const virtualTaskCreationData = { thumbnail, ...otherTaskCreationData };
        const result = await createNewVirtualTask(tutorId, 'student', studentId, virtualTaskCreationData);
        return { virtualTaskId: result };
    });

    fastify.post('/classes/:classId/virtualTasks', {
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
                required: ['title', 'thumbnail', 'beginTime', 'duration', 'weekdays'],
                additionalProperties: false,
                properties: {
                    title: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255,
                    },
                    thumbnail: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    beginDateTime: {
                        type: 'string',
                        format: 'date-time',
                    },
                    duration: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                    weekdays: {
                        type: 'string',
                        pattern: '^[LMXJVSD](,[LMXJVSD])*$'
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const classId = request.params.classId;
        const classMembers = await getClassMemberList(classId);
        if(classMembers.find(tutorId) === undefined) {
            return reply.error(400).send({
                error: 'Not in class'
            });
        }
        /** @type {{ title: string, thumbnail: string?, beginTime: string, duration: string, weekdays: string }} */ 
        const { thumbnail: thumbnailRaw, ...otherTaskCreationData } = request.body;
        const thumbnail = (thumbnailRaw === null) ? null : Buffer.from(thumbnailRaw, 'base64');
        const virtualTaskCreationData = { thumbnail, ...otherTaskCreationData };
        const result = await createNewVirtualTask(tutorId, 'class', classId, virtualTaskCreationData);
        return { virtualTaskId: result };
    });
}