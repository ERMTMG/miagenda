import { checkTutorManagement } from "../../impl/tutor_management.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';
import { getStudentReport, getStudentTasksList } from "../../impl/tasks.js";
import { getTutorManagedStudents, getUserById } from "../../impl/user_management.js";

/**
 * Función auxiliar para transformar un objeto de fecha a un _string_ en formato `YYYY-MM-DD`
 * @param {Date} date 
 */
export function dateToYyyymmdd(date) {
    const yyyy = date.getFullYear().toString().padStart(4, '0');
    const mm = (date.getMonth() + 1).toString().padStart(2, '0');
    const dd = date.getDate().toString().padStart(2, '0');
    return `${yyyy}-${mm}-${dd}`;
}

/**
 * Obtiene una tupla para el intervalo por defecto en que se calculan las fechas para el reporte semanal.
 * @returns {[string, string]} `startDate` es el inicio, `endDate` el final.
 */
export function getDefaultReportStartAndEndDates() {
    const endTimestamp = new Date();
    const startTimestamp = new Date(endTimestamp);
    startTimestamp.setDate(endTimestamp.getDate() - 6);
    const endDate = dateToYyyymmdd(endTimestamp);
    const startDate = dateToYyyymmdd(startTimestamp);
    return [startDate, endDate];
}

/**
 * Define las rutas de la API para la gestión de tareas por parte de tutores (profesionales o familiares). PREFIJO: /api/tutor
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function tutorTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.get('/managedStudents/:studentId/tasks', { // GET /api/tutor/managedStudents/{studentId}/tasks, obtiene todas las tareas reales de un alumno
        schema: {
            querystring: {
                type: 'object',
                properties: {
                    until: {
                        type: 'string',
                        format: 'date-time'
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
                        minimum: 1,
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const tutorId = request.userId;
        /** @type {number} */ const studentId = request.params.studentId;
        /** @type {string | undefined} */ const untilTimeStr = request.query.until;
        const defaultLimit = new Date();
        defaultLimit.setDate(defaultLimit.getDate() + 7); // Fecha por defecto: hoy más siete días
        const untilTime = untilTimeStr ? new Date(untilTimeStr) : defaultLimit;

        const [managementCheck] = await checkTutorManagement(tutorId, studentId);
        if(managementCheck !== true) {
            return reply.code(400).send({
                error: 'Student not managed'
            });
        }
        if(isNaN(untilTime.getTime())) {
            return reply.code(400).send({
                error: 'Invalid date'
            });
        }

        const tasks = await getStudentTasksList(studentId, untilTime);
        return {
            total: tasks.length,
            tasks
        };
    });

    fastify.get('/managedStudents/:studentId/report', { // GET /api/tutor/managedStudents/{studentId}/report, obtiene un reporte oficial de un alumno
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

        const [defaultStartDate, defaultEndDate] = getDefaultReportStartAndEndDates();
        const startDate = request.query.from ?? defaultStartDate;
        const endDate = request.query.to ?? defaultEndDate;
        const report = await getStudentReport(studentId, startDate, endDate);
        return report;
    })

    fastify.get('/managedStudents', async (request, _) => { // GET /api/tutor/managedStudents, obtiene la lista de alumnos a los que gestiona.
        const tutorId = request.userId;
        const studentIds = await getTutorManagedStudents(tutorId);
        const users = [];

        for (const studentId of studentIds) {
            const student = await getUserById(studentId);
            if (student && student.usable) {
            users.push(student);
            }
        }

        return { users };
    });

}