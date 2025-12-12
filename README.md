# BlurryOS
**BlurryOS** es un sistema operativo minimalista de 16-bits desarrollado enteramente en lenguaje ensamblador para la arquitectura x86. Este proyecto académico tiene como objetivo demostrar los fundamentos del funcionamiento de un sistema operativo, incluyendo el proceso de arranque (bootloading), el manejo directo de hardware y la interpretación de comandos básicos.

## Características

*   **Bootloader propio:** Carga el núcleo del sistema desde el disco sin depender de gestores externos.
*   **Kernel Monolítico:** Gestión básica de recursos e interrupciones en un solo binario.
*   **Shell Interactiva:** Intérprete de línea de comandos (CLI) funcional.
*   **Drivers Nativos:** Manejo directo de:
    *   Pantalla (Salida de texto y *scrolling*).
    *   Teclado (Mapeo de scancodes a ASCII).
*   **Comandos Integrados:** `help`, `clear`, `echo`, `time`, `info`, `ver`, `reboot`, `shutdown`.

## Requisitos Previos

Para ensamblar y ejecutar este proyecto, necesitarás las siguientes herramientas instaladas en tu sistema:

*   **[NASM](https://www.nasm.us/):** Ensamblador Netwide (The Netwide Assembler).
*   **[QEMU](https://www.qemu.org/):** Emulador genérico de máquinas y virtualizador de código abierto.

## 🛠️ Construcción (Build)

Para generar la imagen de disco del sistema operativo, utiliza `nasm` para ensamblar el código fuente `boot.asm` en un archivo binario plano ("raw binary").

Abre tu terminal y ejecuta:

```bash
nasm -fbin boot.asm -o boot
```
*Nota: Esto generará un archivo llamado `boot` (sin extensión) que contiene la imagen del sistema.*

## ▶Ejecución

Puedes probar BlurryOS directamente utilizando el emulador QEMU. Simplemente carga el archivo binario generado como si fuera un disquete:

```bash
qemu-system-x86_64 -fda boot
```

### Rutas Especificas (Ejemplo Windows)
Si no tienes las herramientas en tu PATH, los comandos podrían verse así (ajusta las rutas según tu instalación):

**Ensamblar:**
```powershell
"C:\Users\s2212\AppData\Local\bin\NASM\nasm.exe" -fbin boot.asm -o boot
```

**Ejecutar:**
```powershell
"C:\Program Files\qemu\qemu-system-x86_64.exe" -fda boot
```

## Comandos Disponibles

Una vez iniciado el sistema, puedes utilizar los siguientes comandos en la terminal de BlurryOS:

| Comando : Descripción |
| `help` | Muestra la lista de comandos disponibles y su ayuda. |
| `clear` | Limpia la pantalla. |
| `echo [txt]` | Imprime en pantalla el texto ingresado. |
| `time` | Muestra la hora actual (UTC) del sistema. |
| `info` | Muestra información del hardware base (Memoria, Video). |
| `ver` | Muestra la versión actual de BlurryOS. |
| `reboot` | Reinicia el sistema operativo. |
| `shutdown` | Detiene el procesador (Apaga el sistema emulado). |

## Estructura del Proyecto

*   `boot.asm`: Código fuente principal (Bootloader + Kernel).
*   `keymap.inc`: Tabla de mapeo de caracteres para el teclado.
*   `README.md`: Documentación del proyecto.
*   `REPORTE.md`: Informe técnico detallado del desarrollo y funcionamiento.

*Desarrollado como proyecto educativo de Lenguajes y Automatas.*