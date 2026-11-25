import cron from 'node-cron';
import { generateTasksFromRecurrents } from './impl/recurrent_task_generation.js';

export async function runTaskGeneratorWorker() {
    const cronTask = cron.schedule(
        '0 2 * * *', // Se ejecuta todos los días a las 2 de la mañana
        async () => { await generateTasksFromRecurrents(); },
        {
            name: 'recurrent-task-generator',
            noOverlap: true,
            timezone: 'UTC',
        }
    );
    // Ejecución preliminar de la tarea para que se ejecute cada vez que se inicia el servidor (por razones de prueba)
    await cronTask.execute();
}