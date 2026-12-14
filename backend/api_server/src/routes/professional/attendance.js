import { getClassMemberList } from "../../impl/class_management.js";
import { getUserById } from "../../impl/user_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { getDefaultReportStartAndEndDates } from "../tutor/tasks.js";
import { addAttendanceMissesForClass, deleteAttendanceMiss, getAttendanceMissesForStudent } from "../../impl/attendance.js";
import { request } from "node:http";
import { checkTutorManagement } from "../../impl/tutor_management.js";

/**
 * 
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function professionalAttendanceRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.PROFESSIONAL));

    fastify.get('/managedStudents/:studentId/misses', {
        schema: {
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

        const [startDate, endDate] = getDefaultReportStartAndEndDates();
        const misses = await getAttendanceMissesForStudent(studentId, startDate, endDate);
        return {
            total: misses.length,
            misses
        };
    });

    fastify.post('/classes/:classId/misses', {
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
        if(memberIds.indexOf(tutorId) === 1) {
            return reply.code(400).send({
                error: 'Professional not in class'
            });
        }

        /** @type {{ date: string, missingStudentIds: number[] }} */
        const { date: missDate, missingStudentIds } = request.body;
        const result = await addAttendanceMissesForClass(classId, missDate, missingStudentIds);
        return { added: result };
    });

    fastify.delete('/managedStudents/:studentId/misses/:classId/:date', {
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
        if(memberIds.indexOf(tutorId) === 1) {
            return reply.code(400).send({
                error: 'Professional not in class'
            });
        }

        const result = await deleteAttendanceMiss(studentId, classId, missDate);
        return { removed: result };
    });
}