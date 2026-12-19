import { getClassMemberList } from "../../impl/class_management.js";
import { checkTutorManagement } from "../../impl/tutor_management.js";
import { addVirtualTaskStep, canUserSeeVirtualTask, clearVirtualTaskAlternative, createNewVirtualTask, getVirtualTaskDetails, getVirtualTasksList, removeVirtualTask, removeVirtualTaskStep, setVirtualTaskAlternative, setVirtualTaskData } from "../../impl/virtual_tasks.js";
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
 * @typedef {{
 *  title?: string,
 *  thumbnail?: Buffer?,
 *  weekdays?: string | undefined
 * }} VirtualTaskChanges
 */
export let VirtualTaskChanges = {};

/**
 * Elimina el identificador de origen (_source identifier_, parámetro `si=`) en enlaces de YouTube.
 * @param {string | null | undefined} videoLink 
 */
function sanitizeYoutubeLink(videoLink) {
    if (videoLink === undefined || videoLink === null) {
        return null;
    }
    const trimmed = videoLink.trim();
    if (trimmed === '') {
        return null;
    }
    // Hace match si el parámetro `si` es el primer parámetro y existe otro
    const SOURCE_IDENT_REGEX_FIRST_PARAM = /\?si=[A-Za-z0-9_-]+&/;
    // Hace match para cualquier otro `si`, en caso de que el primero falle.
    const SOURCE_IDENT_REGEX = /[?&]si=[A-Za-z0-9_-]+/;
    const firstParamMatch = trimmed.match(SOURCE_IDENT_REGEX_FIRST_PARAM);
    if (firstParamMatch !== null) {
        return trimmed.replace(firstParamMatch[0], '?');
    } else {
        return trimmed.replace(SOURCE_IDENT_REGEX, '');
    }
}

/**
 * Define las rutas de la API para la gestión de tareas virtuales/sugeridas por parte de tutores (profesionales o familiares). PREFIJO: /api/tutor
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function tutorVirtualTaskRoutes(fastify) { 
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.get('/managedStudents/:studentId/virtualTasks', { // GET /api/tutor/managedStudents/:studentId/virtualTasks, ver tareas virtuales asignadas a un alumno específico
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

    fastify.get('/classes/:classId/virtualTasks', { // GET /api/tutor/classes/:classId/virtualTasks, ver tareas virtuales asignadas a una clase entera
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
        const isMember = classMembers.indexOf(tutorId) !== -1;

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

    fastify.post('/managedStudents/:studentId/virtualTasks', { // POST /api/tutor/managedStudents/:studentId/virtualTasks, añadir nueva tarea virtual a alumno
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

    fastify.post('/classes/:classId/virtualTasks', { // POST /api/tutor/classes/:classId/virtualTasks, añadir nueva tarea virtual para todos los alumnos de una clase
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
        const isMember = classMembers.indexOf(tutorId) !== -1;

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

    fastify.get('/virtualTasks/:taskId', { // GET /api/tutor/virtualTasks/:taskId, obtener detalles de una tarea virtual específica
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

    fastify.post('/virtualTasks/:taskId/steps', { // POST /api/tutor/virtualTasks/:taskId/steps, añadir nuevo paso a una tarea virtual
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
                    videoLink: {
                        type: 'string',
                        pattern: "^(?:https?:\\/\\/)?(?:(?:www\\.|m\\.)?youtube\\.com|youtu\\.be|(?:www\\.)?youtube-nocookie\\.com)(?=[\\/?#]|$)[^\\s<>\"']*$"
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
        /** @type {{ stepName: string, pictogramId: string, beginTime?: string, endTime?: string, videoLink?: string }} */
        const { stepName, pictogramId, beginTime, endTime, videoLink: videoLinkRaw } = request.body;
        if(beginTime === undefined && endTime !== undefined
        || beginTime !== undefined && endTime === undefined) {
            return reply.code(400).send({
                error: 'Begin time and end time must be both present or absent'
            });
        }
        const videoLink = sanitizeYoutubeLink(videoLinkRaw);
        const beginEndTimes = (beginTime === undefined || endTime === undefined) ? null : { beginTime, endTime };
        const result = await addVirtualTaskStep(virtualTaskId, stepName, pictogramId, beginEndTimes, videoLink);
        if(result === 'intersect') {
            return reply.code(400).send({
                error: 'Task step must not intersect others'
            });
        }
        return { added: result };
    });

    fastify.delete('/virtualTasks/:taskId/steps/:stepName', { // POST /api/tutor/virtualTasks/:taskId/steps/:stepName, elimina un paso existente de la tarea virtual.
        schema: {
            params: {
                type: 'object',
                required: ['taskId', 'stepName'],
                additionalProperties: false,
                properties: {
                    taskId: {
                        type: 'integer',
                        minimum: 1
                    },
                    stepName: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 128
                    }
                }
            },
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        /** @type {string} */ const stepName = request.params.stepName;
        if(!(await canUserSeeVirtualTask(tutorId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        }

        const result = await removeVirtualTaskStep(virtualTaskId, stepName);
        return { removed: result };
    });

    fastify.put('/virtualTasks/:taskId/alternative', { // PUT /api/tutor/virtualTasks/:taskId/alternative, añadir o modificar una tarea virtual alternativa para la dada.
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
                required: ['alternativeTaskId'],
                additionalProperties: false,
                properties: {
                    alternativeTaskId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const virtualTaskId = request.params.taskId;
        /** @type {number} */ const alternativeTaskId = request.body.alternativeTaskId;
        if(!(await canUserSeeVirtualTask(tutorId, virtualTaskId))) {
            return reply.code(400).send({
                error: 'User can not access virtual task'
            });
        }

        const result = await setVirtualTaskAlternative(virtualTaskId, alternativeTaskId);
        if(result === null) {
            return reply.code(400).send({
                error: 'Alternate task does not exist'
            });
        }
        return { assigned: result };
    });

    fastify.delete('/virtualTasks/:taskId/alternative', { // DELETE /api/tutor/virtualTasks/:taskId/alternative, eliminar la tarea virtual alternativa asignada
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

        const result = await clearVirtualTaskAlternative(virtualTaskId);
        return { removed: result };
    });

    fastify.delete('/virtualTasks/:taskId', { // DELETE /api/tutor/virtualTasks/:taskId, eliminar la tarea virtual entera, incluyendo sus pasos y alternativas.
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

        const result = await removeVirtualTask(virtualTaskId);
        return { removed: result };
    });

    fastify.put('/virtualTasks/:taskId', { // PUT /api/tutor/virtualTasks/:taskId, modificar los datos superficiales de una tarea virtual existente.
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
                required: [],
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
                    weekdays: {
                        type: 'string',
                        pattern: '^[LMXJVSD](,[LMXJVSD])*$'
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

        /** @type {{ title?: string, thumbnail?: string?, weekdays?: string }} */
        const { thumbnail: thumbnailRaw, ...otherChanges } = request.body;
        const thumbnail = (typeof thumbnailRaw === 'string') ? Buffer.from(thumbnailRaw, 'base64') : thumbnailRaw;
        const virtualTaskChanges = { thumbnail, ...otherChanges };
        
        const result = await setVirtualTaskData(virtualTaskId, virtualTaskChanges);
        return { modified: result };
    });
}