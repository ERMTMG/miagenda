import Fastify from 'fastify';
import dbPlugin from './plugins/db.js';
import cookiePlugin from './plugins/cookies.js';
import loginRoutes from './routes/public/login.js';
import adminUserManagerRoutes from './routes/admin/user_management.js';
import publicRoutes from './routes/public/public.js';
import adminClassManagerRoutes from './routes/admin/class_management.js';
import studentTaskRoutes from './routes/student/tasks.js';
import tutorTaskRoutes from './routes/tutor/tasks.js';
import userProfileManagementRoutes from './routes/user/profile_management.js';
import studentConfigRoutes from './routes/student/config.js';
import professionalStudentConfigRoutes from './routes/professional/student_config.js';
import userGeneralTaskRoutes from './routes/user/tasks_general.js';
import publicUserRoutes from './routes/public/users.js';
import tutorVirtualTaskRoutes from './routes/tutor/virtual_tasks.js';
import studentVirtualTaskRoutes from './routes/student/virtual_tasks.js';
import professionalClassRoutes from './routes/professional/classes.js';
import professionalAttendanceRoutes from './routes/professional/attendance.js';

/**
 * Construye la instancia de Fastify con las rutas, la gestión de _cookies_ y el _middleware_ de autenticación.
 * @returns {Promise<import('fastify').FastifyInstance>}
 */
export async function buildApp() {
    const fastify = Fastify({
        logger: true,
    });

    await fastify.register(dbPlugin);
    await fastify.register(cookiePlugin);

    await fastify.register(publicRoutes, {
        prefix: '/api'
    });

    await fastify.register(loginRoutes, {
        prefix: '/api'
    });

    await fastify.register(publicUserRoutes, {
        prefix: '/api'
    });
    
    await fastify.register(userProfileManagementRoutes, {
        prefix: '/api/user'
    });

    await fastify.register(adminUserManagerRoutes, {
        prefix: '/api/admin'
    });

    await fastify.register(adminClassManagerRoutes, {
        prefix: '/api/admin'
    });

    await fastify.register(studentTaskRoutes, {
        prefix: '/api/student'
    });

    await fastify.register(studentVirtualTaskRoutes, {
        prefix: '/api/student'
    });

    await fastify.register(tutorTaskRoutes, {
        prefix: '/api/tutor'
    });

    await fastify.register(tutorVirtualTaskRoutes, {
        prefix: '/api/tutor'
    })

    await fastify.register(userGeneralTaskRoutes, {
        prefix: '/api/tasks'
    });

    await fastify.register(studentConfigRoutes, {
        prefix: '/api/student'
    });
    
    await fastify.register(professionalStudentConfigRoutes, {
        prefix: '/api/professional'
    });

    await fastify.register(professionalClassRoutes, {
        prefix: '/api/professional'
    });

    await fastify.register(professionalAttendanceRoutes, {
        prefix: '/api/professional'
    });
    
    return fastify;
}