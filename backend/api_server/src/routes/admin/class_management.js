import {
    addClassMember,
    createClass,
    getClassCount,
    getClassesList,
    getClassByName,
    getClassMemberList,
    removeClass,
    removeClassMember,
    updateClass,
} from "../../impl/class_management.js";
import { authenticate, requireRole, UserRole } from "../../middleware/authentication.js";

const MAX_CLASS_IMAGE_BASE64_LENGTH = 11_200_000; // Aproximadamente 8 MiB de imagen.
const CLASS_BODY_LIMIT = 12 * 1024 * 1024;
const DAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

const scheduleSchema = {
    type: 'object',
    required: ['day', 'startTime', 'endTime'],
    additionalProperties: false,
    properties: {
        day: { type: 'string', enum: DAYS },
        startTime: {
            anyOf: [
                { type: 'string', pattern: '^([01]\\d|2[0-3]):[0-5]\\d$' },
                { type: 'null' },
            ],
        },
        endTime: {
            anyOf: [
                { type: 'string', pattern: '^([01]\\d|2[0-3]):[0-5]\\d$' },
                { type: 'null' },
            ],
        },
    },
};

const imageBlobSchema = {
    anyOf: [
        { type: 'string', maxLength: MAX_CLASS_IMAGE_BASE64_LENGTH },
        { type: 'null' },
    ],
};

const classDataProperties = {
    className: { type: 'string', minLength: 1, maxLength: 64 },
    classroom: { type: 'string', maxLength: 128 },
    teacher: { type: 'string', maxLength: 128 },
    pictogramId: { type: 'string', maxLength: 255 },
    imageBlob: imageBlobSchema,
    schedules: { type: 'array', maxItems: 32, items: scheduleSchema },
};

/**
 * Rutas administrativas de las clases. Todas requieren sesión y rol administrador.
 * Prefijo: /api/admin
 */
export default async function adminClassManagerRoutes(fastify) {
    fastify.addHook('preHandler', authenticate);
    fastify.addHook('preHandler', requireRole(UserRole.ADMINISTRATOR));

    fastify.post('/classes', {
        bodyLimit: CLASS_BODY_LIMIT,
        schema: {
            body: {
                type: 'object',
                required: ['className', 'classroom', 'teacher', 'schedules'],
                additionalProperties: false,
                properties: classDataProperties,
            },
        },
    }, async (request, reply) => {
        const { className, classroom, teacher, schedules, pictogramId, imageBlob } = request.body;
        const created = await createClass({
            className: className.trim(),
            classroom: classroom.trim(),
            teacher: teacher.trim(),
            schedules,
            pictogramId: pictogramId ?? 'class',
            imageBlob: typeof imageBlob === 'string' ? Buffer.from(imageBlob, 'base64') : null,
        });

        if (!created) {
            return reply.code(409).send({ error: 'Ya existe una clase con ese nombre.' });
        }
        return reply.code(201).send({ created: true, className: className.trim() });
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
                        minimum: 1
                    },
                    pageSize: {
                        type: 'integer',
                        minimum: 16,
                        maximum: 128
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
            page,
            pageSize,
            totalClasses,
            totalPages
        };
    });

    fastify.get('/classes/:className', {
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: { className: { type: 'string', minLength: 1, maxLength: 64 } },
            },
        },
    }, async (request, reply) => {
        const classData = await getClassByName(request.params.className);
        if (classData === null) {
            return reply.code(404).send({ error: 'La clase no existe.' });
        }
        return classData;
    });

    fastify.put('/classes/:className', {
        bodyLimit: CLASS_BODY_LIMIT,
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: { className: { type: 'string', minLength: 1, maxLength: 64 } },
            },
            body: {
                type: 'object',
                required: ['className', 'classroom', 'teacher', 'schedules'],
                additionalProperties: false,
                properties: classDataProperties,
            },
        },
    }, async (request, reply) => {
        const oldClassName = request.params.className;
        const { className, classroom, teacher, schedules, pictogramId } = request.body;
        const hasImageBlob = Object.prototype.hasOwnProperty.call(request.body, 'imageBlob');
        const imageBlob = hasImageBlob
            ? (typeof request.body.imageBlob === 'string'
                ? Buffer.from(request.body.imageBlob, 'base64')
                : null)
            : undefined;

        const result = await updateClass(oldClassName, {
            className: className.trim(),
            classroom: classroom.trim(),
            teacher: teacher.trim(),
            schedules,
            pictogramId,
            imageBlob,
        });

        if (result === 'not-found') {
            return reply.code(404).send({ error: 'No se encontró la clase que se quería modificar.' });
        }
        if (result === 'duplicate') {
            return reply.code(409).send({ error: 'Ya existe otra clase con ese nombre.' });
        }
        return { modified: true, className: className.trim() };
    });

    fastify.delete('/classes/:className', {
        schema: {
            params: {
                type: 'object',
                required: ['className'],
                additionalProperties: false,
                properties: { className: { type: 'string', minLength: 1, maxLength: 64 } },
            },
        },
    }, async (request, reply) => {
        const removed = await removeClass(request.params.className);
        if (!removed) return reply.code(404).send({ error: 'La clase no existe.' });
        return { removed: true };
    });

    fastify.get('/classes/:className/members', async (request) => ({
        userIds: await getClassMemberList(request.params.className),
    }));

    fastify.post('/classes/:className/members', {
        schema: {
            body: {
                type: 'object',
                required: ['userId'],
                additionalProperties: false,
                properties: { userId: { type: 'integer', minimum: 1 } },
            },
        },
    }, async (request, reply) => {
        const result = await addClassMember(request.params.className, request.body.userId);
        if (result === 'invalid') {
            return reply.code(400).send({ error: 'Usuario inexistente o con un rol no permitido.' });
        }
        return { added: result };
    });

    fastify.delete('/classes/:className/members/:memberId', {
        schema: {
            params: {
                type: 'object',
                required: ['className', 'memberId'],
                additionalProperties: false,
                properties: {
                    className: { type: 'string', minLength: 1, maxLength: 64 },
                    memberId: { type: 'integer', minimum: 1 },
                },
            },
        },
    }, async (request) => {
        const removed = await removeClassMember(
            request.params.className,
            Number(request.params.memberId),
        );
        return { removed };
    });
}
