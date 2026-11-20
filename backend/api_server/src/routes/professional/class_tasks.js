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
                required: ['name', 'thumbnail', 'descriptionTxt', 'descriptionPictograms', 'descriptionAudio', 'beginTime', 'duration'],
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
                    descriptionTxt: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    descriptionPictograms: {
                        type: 'string',
                        nullable: true,
                        contentEncoding: 'base64',
                    },
                    descriptionAudio: {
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
            name, thumbnail: thumbnailRaw, 
            descriptionTxt: txtRaw, descriptionPictograms: pictogramsRaw, descriptionAudio: audioRaw, 
            beginTime: beginTimeRaw, duration 
        } = request.body; 
        const allBlobs = [txtRaw, pictogramsRaw, audioRaw];
        if(!(allBlobs.every(blob => blob === null) || allBlobs.every(blob => blob !== null))) { // O sea, solo es válido si los tres son nulos o los tres son no nulos
            return reply.code(400).send({
                error: "All three descriptions must be either present or absent at the same time"
            });
        }
        /** @type {number[]} */ const createdTaskIds = [];
        for(const studentId of finalStudentIdList) {
            const { representationMode } = await getStudentConfig(studentId);
            /** @type {TaskCreationData} */
            const taskCreationData = {
                title: name,
                thumbnail: (thumbnailRaw === null ? null : Buffer.from(thumbnailRaw, 'base64')),
                descriptionMode: representationMode,
                beginTime: new Date(beginTimeRaw),
                duration
            }
            switch (representationMode) {
                case "txt": {
                    taskCreationData.description = (txtRaw === null ? null : Buffer.from(txtRaw, 'base64'));
                } break;
                case "pictogram": {
                    taskCreationData.description = (pictogramsRaw === null ? null : Buffer.from(pictogramsRaw, 'base64'));
                } break;
                case "audio": {
                    taskCreationData.description = (audioRaw === null ? null : Buffer.from(audioRaw, 'base64'));
                } break;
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