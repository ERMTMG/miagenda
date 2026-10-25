CREATE DATABASE miagenda_db CHARACTER SET utf8mb4;

CREATE USER 'miagenda'@'localhost' IDENTIFIED BY 'cambiameporfavor';

GRANT ALL PRIVILEGES ON miagenda_db.* TO 'miagenda'@'localhost';
