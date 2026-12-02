import { getClassMemberList } from "../../impl/class_management.js";
import { checkTutorManagement } from "../../impl/tutor_management.js";
import { addVirtualTaskStep, canUserSeeVirtualTask, createNewVirtualTask, getVirtualTaskDetails, getVirtualTasksList } from "../../impl/virtual_tasks.js";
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
        const isMember = Array.isArray(classMembers) && classMembers.some((member) => {
            if (typeof member === 'number') return member === tutorId;
            if (member && typeof member === 'object') {
                return Number(member.id ?? member.userId ?? member.user_id) === tutorId;
            }
            return Number(member) === tutorId;
        });

if (!isMember) {
    return reply.code(400).send({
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
                    beginTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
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
                    beginTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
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
        const isMember = Array.isArray(classMembers) && classMembers.some((member) => {
            if (typeof member === 'number') return member === tutorId;
            if (member && typeof member === 'object') {
                return Number(member.id ?? member.userId ?? member.user_id) === tutorId;
            }
            return Number(member) === tutorId;
        });

        if (!isMember) {
            return reply.code(400).send({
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

    fastify.get('/virtualTasks/:taskId', {
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        if(!(await canUserSeeVirtualTask(tutorId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        } 
        const virtualTaskDetails = await getVirtualTaskDetails(virtualTaskId);
        return virtualTaskDetails;
    });

    fastify.post('/virtualTasks/:taskId/steps', {
        schema: {
            params: {
                type: 'object',
                required: ['taskId'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
            body: {
                type: 'object',
                required: ['stepName', 'pictogramId'],
                additionalProperties: false,
                properties: {
                    stepName: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 128,
                    },
                    pictogramId: {
                        type: 'string',
                        minLength: 1,
                        maxLength: 255
                    },
                    beginTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                    endTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        if(!(await canUserSeeVirtualTask(tutorId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        }
        /** @type {{ stepName: string, pictogramId: string, beginTime?: string, endTime?: string }} */
        const { stepName, pictogramId, beginTime, endTime } = request.body;
        if(beginTime === undefined && endTime !== undefined
        || beginTime !== undefined && endTime === undefined) {
            return reply.code(400).send({
                error: 'Begin time and end time must be both present or absent'
            });
        }
        const beginEndTimes = (beginTime === undefined || endTime === undefined) ? null : { beginTime, endTime };
        const result = await addVirtualTaskStep(virtualTaskId, stepName, pictogramId, beginEndTimes);
        if(result === 'intersect') {
            return reply.code(400).send({
                error: 'Task step must not intersect others'
            });
        }
        return { added: result };
    });
}