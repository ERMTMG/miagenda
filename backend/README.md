# Directorio del _back-end_
En este directorio se contiene lo relativo al _back-end_ de la aplicación y su comunicación con el _front-end_.

### _Setup_: Cómo instalar el servidor localmente
Para hacer pruebas de la aplicación es conveniente hacer que el _back-end_ funcione de forma local. Para ello, tu máquina debe de tener instalados **MariaDB v15.1** ó superior y **Node.js v24.15.0** ó superior. Puede comprobarse que se hayan instalado correctamente introduciendo estos comandos en una terminal y esperando una salida similar:
```
$ mariadb --version
mariadb  Ver 15.1 Distrib 10.11.14-MariaDB, for debian-linux-gnu (x86_64) using  EditLine wrapper
$ nodejs --version
v24.15.0
```
Una vez se ha comprobado, los pasos para hacer que el servidor funcione son los siguientes:

1. Modificar la configuración de MariaDB para permitir eventos automáticos. El archivo de configuración está en `/etc/mysql/my.cnf` en muchos sistemas Linux. Edítalo con tu editor de texto preferido, añadiendo las líneas:
```
[mysqld]
event_scheduler=ON
```
Y después reinicia el servidor de MariaDB, con el comando siguiente en sistemas Linux:
```sh 
$ sudo sysctl restart mariadb
```

2. Crear un archivo `.env` en el directorio `api_server/` del proyecto de API Node.js. Este archivo tendrá los valores de las variables de entorno con credenciales para acceso a la base de datos. En ese mismo directorio se proporciona un archivo de ejemplo, `.env_example`, que se puede copiar haciendo los siguientes cambios:
    - En la variable `DATABASE_URL`, el `cambiameporfavor` tras los dos puntos es la contraseña provisional del usuario de la base de datos. Cámbiala a una contraseña nueva y asegúrate de _solo usar caracteres ASCII_. 

3. Modificar el _script_ `db/setup.sql`, cambiando la contraseña asignada al usuario `miagenda@localhost` para que coincida con la nueva contraseña puesta en el archivo `.env`.

4. Ejecutar el _script_ anterior _con permisos de administrador_. En un sistema Linux, esto se puede hacer con el siguiente comando:
```sh
$ sudo mariadb < db/setup.sql # (desde este directorio)
``` 
Una vez hayas ejecutado el _script_, asegúrate de _deshacer la modificación_ para que no se guarden los cambios en el repositorio cuando hagas _commits_ próximamente.

5. Hacer el _setup_ para el proyecto de Node.js. Moviéndose al directorio `api_server/`, ejecutar los siguientes comandos desde una terminal (de nuevo, se asume un sistema Linux):
```sh
$ npm ci                # Instala las dependencias
$ npm run db:migrate    # Ejecuta las migraciones de la BD 
```

### Tras el _setup_ 
Cuando se hace `pull` del repositorio, debe tenerse en cuenta que los _commits_ incorporados podrían haber cambiado la base de datos. Estos cambios se ven reflejados en los archivos de migración localizados en el directorio `db/migrations`, pero no se realizan de forma local hasta que se ejecutan dichos archivos. Por tanto, cada vez que se haga _pull_, **deberá posteriormente volver a ejecutarse el comando `npm run db:migrate` desde el directorio del proyecto de Node.js**.
```sh 
$ git pull origin main
$ npm run db:migrate
```
