import { getClassMemberList } from "../../impl/class_management.js";
import { getUserById } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { getDefaultReportStartAndEndDates } from "../tutor/tasks.js";
import { addAttendanceMissesForClass, deleteAttendanceMiss, getAttendanceMissesForStudent } from "../../impl/attendance.js";
import { request } from "node:http";
import { checkTutorManagement } from "../../impl/tutor_management.js";

/**
 * Define las rutas de la API para la gestión de asistencia por parte de profesionales. PREFIJO: /api/professional
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function professionalAttendanceRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.PROFESSIONAL));

    fastify.get('/managedStudents/:studentId/misses', { // GET /api/professional/managedStudents/:studentId/misses, ver faltas de asistencia la última semana.
        schema: {
            querystring: {
                type: 'object',
                additionalProperties: false,
                properties: {
                    from: {
                        type: 'string',
                        pattern: '^\\d{4}-\\d{2}-\\d{2}$'
                    },
                    to: {
                        type: 'string',
                        pattern: '^\\d{4}-\\d{2}-\\d{2}$'
                    }
                }
            },
            params: {
                type: 'object',
                required: ['studentId'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1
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

        const startDate = request.query.from ?? '2000-01-01';
        const endDate = request.query.to ?? '2100-12-31';
        const misses = await getAttendanceMissesForStudent(studentId, startDate, endDate);
        return {
            total: misses.length,
            misses
        };
    });

    fastify.post('/classes/:classId/misses', { // POST /api/professional/classes/:classId/misses, añadir nuevas faltas
        schema: {
            params: {
                type: 'object',
                required: ['classId'],
                additionalProperties: false,
                properties: {
                    classId: {
                        type: 'integer',
                        minimum: 1
                    }
                }
            },
            body: {
                type: 'object',
                required: ['date', 'missingStudentIds'],
                additionalProperties: false,
                properties: {
                    date: {
                        type: 'string',
                        pattern: '^\\d\\d\\d\\d-(0\\d|1[012])-([012]\\d|3[01])$',
                    },
                    missingStudentIds: {
                        type: 'array',
                        items: {
                            type: 'integer',
                            minimum: 1
                        }
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const classId = request.params.classId;
        const memberIds = await getClassMemberList(classId);
        const isMember = memberIds.some((member) => {
            const memberId = (member !== null && typeof member === 'object')
                ? (member.id ?? member.userId ?? member.user_id)
                : member;
            return Number(memberId) === Number(tutorId);
        });
        if (!isMember) {
            return reply.code(400).send({
                error: 'Professional not in class'
            });
        }

        /** @type {{ date: string, missingStudentIds: number[] }} */
        const { date: missDate, missingStudentIds } = request.body;
        if (missingStudentIds.length === 0) {
            return { added: true };
        }
        const result = await addAttendanceMissesForClass(classId, missDate, missingStudentIds);
        return { added: result };
    });

    fastify.delete('/managedStudents/:studentId/misses/:classId/:date', { // DELETE /api/professional/managedStudents/:studentId/misses/:classId/:date, elimina una falta previa
        schema: {
            params: {
                type: 'object',
                required: ['studentId', 'classId', 'date'],
                additionalProperties: false,
                properties: {
                    studentId: {
                        type: 'integer',
                        minimum: 1
                    },
                    classId: {
                        type: 'integer',
                        minimum: 1
                    },
                    date: {
                        type: 'string',
                        pattern: '^\\d\\d\\d\\d-(0\\d|1[012])-([012]\\d|3[01])$',
                    },
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {{ studentId: number, classId: number, date: string }} */ 
        const { studentId, classId, date: missDate } = request.params;
        const [managementCheck] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        const memberIds = await getClassMemberList(classId);
        const isMember = memberIds.some((member) => {
            const memberId = (member !== null && typeof member === 'object')
                ? (member.id ?? member.userId ?? member.user_id)
                : member;
            return Number(memberId) === Number(tutorId);
        });
        if (!isMember) {
            return reply.code(400).send({
                error: 'Professional not in class'
            });
        }

        const result = await deleteAttendanceMiss(studentId, classId, missDate);
        return { removed: result };
    });
}