# Vaultwarden en Synology (solo red local)

Kit para instalar [Vaultwarden](https://github.com/dani-garcia/vaultwarden) (servidor compatible con Bitwarden) en una NAS Synology con **Container Manager**, accesible **solo desde la red local**, con HTTPS y certificado de una CA propia.

**No se abre ningún puerto en el router.** El 8443 nunca se abre hacia Internet.

> Hecho por [ATX Informática](https://www.atx-informatica.com) · 25 años aportando soluciones

## Contenido

- `docker-compose.yml`: proyecto de Container Manager (plantilla).
- `scripts/crear-certificados.sh`: crea la CA y el certificado.
- `scripts/renovar-certificado.sh`: renueva el certificado (cada ~2 años).

## Datos que necesitas antes de empezar

- IP fija de la NAS, volumen donde irá la carpeta `docker` y usuario administrador de DSM.
- Correo de la cuenta principal de Vaultwarden.

## 1. Preparar la NAS

- IP fija: Panel de control → Red → Interfaz de red → LAN 1 → Editar → Manual. Comprueba que esa IP no la reparte el DHCP del router.
- Centro de paquetes → instala **Container Manager** (crea la carpeta compartida `docker`).

## 2. SSH (solo durante la instalación)

- Panel de control → Terminal y SNMP → Habilitar servicio SSH → Aplicar.
- En el PC, PowerShell: `ssh USUARIO@IP_DEL_NAS` y después `sudo -i`.

## 3. Certificados

1. Sube `scripts/crear-certificados.sh` a la NAS (File Station, carpeta `docker`) y edita los cuatro valores del principio (`VOLUMEN`, `IP`, `NOMBRE_CA`, `ORG`).
2. Por SSH: `sh /volumeX/docker/crear-certificados.sh`
3. Debe salir `IP Address` con la IP y `CA:TRUE`.

La clave privada de la CA queda en `docker/vaultwarden/ca-privada`, fuera de la carpeta que ve el contenedor.

## 4. Token del panel /admin

1. Por SSH en la NAS, como root (`sudo -i`):

   ```sh
   docker run --rm -it vaultwarden/server:latest /vaultwarden hash
   ```

2. Escribe dos veces la contraseña del panel (no se ve al escribir). Apúntala. Escríbela con el teclado del equipo, no a través de un programa de control remoto.
3. Sale una línea `ADMIN_TOKEN='$argon2id$v=19$m=...'`. Copia solo lo de dentro de las comillas.
4. En el YAML escribe cada `$` doble (`$$`). Por ejemplo, `$argon2id$v=19$m=65540,t=3,p=4$AAAA$BBBB` queda `$$argon2id$$v=19$$m=65540,t=3,p=4$$AAAA$$BBBB`.
5. En `/admin` se entra con la contraseña del paso 2, **no** con el texto `$argon2id`.

## 5. Proyecto en Container Manager

1. Proyecto → Crear. Nombre `vaultwarden`. Ruta `/docker/vaultwarden` (selecciona la carpeta `vaultwarden`; comprueba que la ruta **no** es solo `/docker`).
2. Origen: Crear docker-compose.yml. Pega `docker-compose.yml` con la IP y el token.
3. Web Station: no marques nada. Hecho. El contenedor debe quedar en verde.

Si sale «Bind mount failed», la ruta del proyecto está mal: elimina el proyecto, borra el `compose.yaml` suelto que quede en `docker` y créalo otra vez.

## 6. Instalar la CA en el PC y probar

1. File Station → `docker/vaultwarden/certs` → descarga **solo** `ca.crt` (nunca los `.key`).
2. Windows: doble clic → Instalar certificado → Equipo local → Colocar todos los certificados en: «Entidades de certificación raíz de confianza» → Finalizar.
3. Chrome: `chrome://restart`. Abre `https://IP_DEL_NAS:8443`: no debe salir ningún aviso.
4. Para comprobarlo: Windows+R → `certlm.msc` → Entidades de certificación raíz de confianza → Certificados.

## 7. Si sigue saliendo «No es seguro» (antivirus ESET)

1. Pulsa el aviso → El certificado no es válido → Emitido por. Si pone **ESET SSL Filter CA**, el antivirus está interceptando la conexión.
2. ESET → Configuración avanzada (F5) → Protecciones → Filtrado de protocolos SSL/TLS → Reglas de certificados → Editar → Añadir → URL `https://IP_DEL_NAS:8443` (escrita a mano, sin espacios) o archivo `vault.crt`. Acción de acceso: Permitir. Acción de análisis: Ignorar. Aceptar en todo.
3. Si ESET está bloqueado, se gestiona desde ESET PROTECT: añade la regla en la política.

## 8. Cuenta principal y cerrar registros

1. Crea la cuenta en la web. Apunta la contraseña maestra: **no se puede recuperar**.
2. Container Manager → Proyecto → vaultwarden → Detener → Configuraciones de YAML → Editar → `SIGNUPS_ALLOWED: "false"` → Guardar → Construir.
3. Comprueba el panel `https://IP_DEL_NAS:8443/admin`.

## 9. Certificado también para DSM (opcional)

Quita el aviso de certificado al entrar en DSM.

1. Descarga `vault.crt`, `vault.key` y `ca.crt`.
2. Panel de control → Seguridad → Certificado → Agregar → Importar: clave privada `vault.key`, certificado `vault.crt`, intermedio `ca.crt`.
3. Configuración → pon el certificado nuevo en todos los servicios (sobre todo «Predeterminado del sistema»). **No** pulses Restablecer.
4. Borra `vault.key` del PC al terminar.

## 10. Cerrar

Desactiva SSH y guarda todas las contraseñas en un sitio seguro.

## 11. Copia con Hyper Backup

- Disco USB: si viene en NTFS se puede usar tal cual (carpeta `usbshare1`).
- Hyper Backup → + → Tarea de copia de seguridad de datos → Carpetas y paquetes → Carpeta local y USB → Varias versiones.
- Destino: `usbshare1` (**nunca** una carpeta del propio disco de la NAS).
- Origen: despliega `docker` y marca solo `vaultwarden`. Aplicaciones: ninguna.
- Comprimir, cifrado del lado cliente (apunta la contraseña y guarda la clave `.pem` fuera de la NAS), diario a las 03:00, integridad semanal, rotación de 30 versiones.

## En cada equipo nuevo

Instala `ca.crt`, añade la regla de ESET si la tiene y configura Bitwarden en «Autoalojado» con la URL `https://IP_DEL_NAS:8443`.

## Alta de usuarios

`/admin` → Users → Invite User → correo exacto. La persona se registra en `https://IP_DEL_NAS:8443/#/signup` con ese correo.

## Mantenimiento

- Actualiza una vez al mes: Container Manager → Proyecto → vaultwarden → Acción → Construir.
- Renueva el certificado antes de que caduque (825 días) con `scripts/renovar-certificado.sh`. Después reinicia el proyecto, vuelve a importar el certificado en DSM si lo usas y rehaz la regla de ESET en los equipos que la tengan.

## Seguridad

Este repositorio no contiene ninguna contraseña, clave ni certificado real. El `.gitignore` impide subir por error claves, certificados, `.env` y las carpetas `data`, `certs` y `ca-privada`. Si haces un fork para tu instalación, **no subas nunca** tu `docker-compose.yml` con el token puesto.

## Licencia

[MIT](LICENSE). Úsalo bajo tu responsabilidad.
