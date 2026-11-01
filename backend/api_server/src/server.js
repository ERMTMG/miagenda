import fastify from "fastify";
import { buildApp } from "./app.js";

const app = await buildApp();

try {
    app.listen({
        port: process.env.APP_PORT || 3000,
        host: '0.0.0.0',
    });
} catch(err) {
    app.log.error(err);
    process.exit(1);
}