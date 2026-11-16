import { addTaskStep, getTaskUserInfo } from "../../impl/tasks.js";
import { getUserRole } from "../../impl/user_management.js";
import { authenticate, requireRole, requireRoleAnyOf, UserRole } from "../../middleware/authentication.js";
import * as fastify from 'fastify';

/**
 * 
 * @param {number} userId 
 * @param {number} taskId 
 */
async function isUserAllowedToSeeTask(userId, taskId) {
    const taskUserInfo = await getTaskUserInfo(taskId);
    if(taskUserInfo === null) {
        return false;
    }
    const { studentId: taskStudentId, authorId: taskAuthorId } = taskUserInfo;
    const userRole = await getUserRole(userId);
    if(userRole === UserRole.STUDENT) {
        return userId === taskStudentId;
    } else if(userRole === UserRole.ADMINISTRATOR || userRole === UserRole.FAMILY_TUTOR) {
        return userId === taskAuthorId;
    } else {
        return false;
    }
}

/**
 * 
 * @param {fastify.FastifyInstance} fastify 
 */
export default async function userGeneralTaskRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRoleAnyOf([UserRole.STUDENT, UserRole.PROFESSIONAL, UserRole.FAMILY_TUTOR]));

    fastify.post('/:taskId/steps', {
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
                required: ['step', 'beginTime', 'endTime'],
                additionalProperties: false,
                properties: {
                    step: {
                        type: 'string',
                        minLength: 4,
                        maxLength: 64,
                    },
                    beginTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    },
                    endTime: {
                        type: 'string',
                        pattern: "^([01]\\d|2[0-3]):[0-5]\\d:[0-5]\\d$"
                    }
                }
            }
        }
    }, async (request, reply) => {
        /** @type {number} */ const userId = request.userId;
        /** @type {number} */ const taskId = request.params.taskId;
        if(Number.isNaN(taskId)) {
            return reply.code(400).send({
                error: 'Invalid task ID'
            });
        }
        const taskUserInfo = await getTaskUserInfo(taskId);
        if(taskUserInfo === null) {
            return reply.code(400).send({
                error: 'Task does not exist'
            });
        } else if(userId !== taskUserInfo.authorId) {
            return reply.code(400).send({
                error: 'Task not owned'
            });
        }

        /** @type {{ step: string, beginTime: string, endTime: string }} */ 
        const { step, beginTime, endTime } = request.body;
        const result = await addTaskStep(taskId, step, beginTime, endTime);
        if(result === 'invalid') {
            return reply.code(400).send({
                error: 'Task steps cannot intersect or exceed task duration'
            });
        } else {
            return { added: result };
        }
    });
}