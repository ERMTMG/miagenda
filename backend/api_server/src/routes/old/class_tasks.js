import { getClassesOfUser, getClassMemberList } from "../../impl/class_management.js";
import { getStudentConfig } from "../../impl/student_config.js";
import { getTutorManagedStudents } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { TaskCreationData } from "../student/tasks.js";
import { createNewStudentTask } from "../../impl/tasks.js";
import { error } from "node:console";

/**
 * Define las rutas de la API para la gestión de tareas colectivas para clases. PREFIJO: /api/professional
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function professionalClassTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.PROFESSIONAL));

    fastify.get('/classes', async (request, _) => { // GET /api/professional/classes, obtener todas las clases en las que está un profesional
        /** @type {number} */ const profId = request.userId;
        const classes = await getClassesOfUser(profId)
        return { classes };
    });

    fastify.post('/classes/:classId/tasks', { // POST /api/professional/classes/{classId}/tasks, publicar tarea nueva para todos los alumnos de una clase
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
                required: ['name', 'thumbnail', 'beginTime', 'duration'],
                additionalProperties: false,
                properties: {
                    name: {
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
                        format: 'date-time',
                    },
                    duration: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const profId = request.userId;
        /** @type {number} */ const classId = request.params.classId;
        if(Number.isNaN(classId)) {
            return reply.code(400).send({
                error: 'Invalid class ID'
            });
        }
        const managedStudentIds = await getTutorManagedStudents(profId, 'professional');
        const classMemberIds = await getClassMemberList(classId);
        const finalStudentIdList = classMemberIds.filter(memberId => managedStudentIds.includes(memberId)); // Interseca ambos arrays
        /**
         * @type {{
         *  name: string,
         *  thumbnail: string?,
         *  descriptionTxt: string?,
         *  descriptionPictograms: string?,
         *  descriptionAudio: string?,
         *  beginTime: string,
         *  duration: string,
         * }} */
        const { 
            name, 
            thumbnail: thumbnailRaw, 
            beginTime: beginTimeRaw, 
            duration 
        } = request.body; 
        /** @type {number[]} */ const createdTaskIds = [];
        for(const studentId of finalStudentIdList) {
            const { representationMode } = await getStudentConfig(studentId);
            /** @type {TaskCreationData} */
            const taskCreationData = {
                title: name,
                thumbnail: (thumbnailRaw === null ? null : Buffer.from(thumbnailRaw, 'base64')),
                beginTime: new Date(beginTimeRaw),
                duration
            }
            const taskId = await createNewStudentTask(studentId, profId, taskCreationData, 'onschool');
            if(taskId === null) {
                return reply.code(400).send({
                    error: "Task must be on school time"
                });
            }
            createdTaskIds.push(taskId);
        }
        return {
            taskIds: createdTaskIds
        };
    })
}