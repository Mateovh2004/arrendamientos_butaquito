# Arrendamientos Butaquito – Inventario Digital

| | |
|---|---|
| Integrantes | Juan José López Echeverri, Mateo Vasquez Hoyos, Juan David Martínez |
| Curso y grupo | Programación Móvil (IF2004), grupo 601 |
| Fecha | Por definir |
| Versión | 1.0 |

## Tabla de contenido

- [Arrendamientos Butaquito – Inventario Digital](#arrendamientos-butaquito--inventario-digital)
  - [Tabla de contenido](#tabla-de-contenido)
  - [1. Descripción general](#1-descripción-general)
  - [Versiones y ejecución](#versiones-y-ejecución)
  - [Configuración local de Firebase](#configuración-local-de-firebase)
  - [2. Problema](#2-problema)
  - [3. Objetivos](#3-objetivos)
    - [3.1 Objetivo general](#31-objetivo-general)
    - [3.2 Objetivos específicos](#32-objetivos-específicos)
  - [4. Stakeholders, actores y roles](#4-stakeholders-actores-y-roles)
  - [5. Alcance](#5-alcance)
    - [5.1 Incluye](#51-incluye)
    - [5.2 No incluye](#52-no-incluye)
  - [6. Funcionalidades](#6-funcionalidades)
  - [7. Requerimientos funcionales](#7-requerimientos-funcionales)
  - [8. Requerimientos no funcionales](#8-requerimientos-no-funcionales)
  - [9. Reglas de negocio](#9-reglas-de-negocio)
  - [10. Modelo de datos](#10-modelo-de-datos)
  - [11. Pantallas y mapa de navegación](#11-pantallas-y-mapa-de-navegación)
  - [12. Mockup](#12-mockup)
    - [P-01 Login](#p-01-login)
    - [P-02 Lista de inmuebles](#p-02-lista-de-inmuebles)
    - [P-04 Crear inventario](#p-04-crear-inventario)
    - [Detalle de espacio (parte de P-04)](#detalle-de-espacio-parte-de-p-04)
    - [Resumen antes de finalizar (parte de P-05)](#resumen-antes-de-finalizar-parte-de-p-05)
    - [P-06 Enviar inventario](#p-06-enviar-inventario)
  - [13. Historias de usuario, casos de uso, restricciones y supuestos](#13-historias-de-usuario-casos-de-uso-restricciones-y-supuestos)
    - [Historias de usuario](#historias-de-usuario)
    - [Casos de uso](#casos-de-uso)
    - [Restricciones](#restricciones)
    - [Supuestos](#supuestos)
  - [14. Arquitectura técnica y navegación implementada](#14-arquitectura-técnica-y-navegación-implementada)
  - [15. Preparación para la sustentación](#15-preparación-para-la-sustentación)
  - [16. Aportes por integrante](#16-aportes-por-integrante)
  - [Definición completa del proyecto](docs/definicion.md)
  - [Historial de cambios](#historial-de-cambios)
  - [Referencias](#referencias)
  - [Declaración de uso de inteligencia artificial](#declaración-de-uso-de-inteligencia-artificial)

## 1. Descripción general

Arrendamientos Butaquito es una aplicación móvil construida en Flutter que digitaliza el proceso de inventario de inmuebles. Permite que un inventarista registre, por espacio y elemento, el estado físico de un inmueble con fotografías y novedades, y que ese inventario se envíe por correo a la persona interesada (propietario, inquilino o asesor) sin depender de papel.

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android1.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android2.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android3.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android4.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android5.png)

![Captura real de Arrendamientos Butaquito en Android](assets/img/screenshots/app-android6.png)
## Versiones y ejecución

El proyecto fija **Flutter 3.47.3** y **Dart 3.13.3** en la configuración de FVM. Verifica las versiones activas antes de compilar:

```powershell
dart pub global activate fvm
fvm install
fvm flutter --version
```

Desde la raíz del proyecto, con FVM instalado y `env.json` configurado:

```powershell
fvm flutter pub get
fvm flutter run --dart-define-from-file=env.json
```

Si ya activaste Flutter 3.47.3 en el `PATH`, también puedes ejecutar `flutter pub get` y `flutter run --dart-define-from-file=env.json`.

## Configuración local de Firebase

Android y Web usan el proyecto `arrendamientosbutaquito`. Para generar o actualizar la configuración local, instala Firebase CLI y FlutterFire CLI, inicia sesión y ejecuta:

```powershell
flutterfire configure --project=arrendamientosbutaquito --platforms=android,web
```

FlutterFire genera `android/app/google-services.json` y actualiza `lib/firebase_options.dart`. El archivo de Android se necesita localmente para compilar, pero está excluido de Git.

Copia `.env.example` como `env.json` y completa localmente las variables requeridas. Las claves se obtienen en Firebase Console, en la configuración del proyecto y de sus aplicaciones. No compartas ni subas `env.json`:

| Variable | Uso |
|---|---|
| `FIREBASE_API_KEY` | Firebase Web |
| `FIREBASE_ANDROID_API_KEY` | Firebase Android |
| `FIREBASE_IOS_API_KEY` | Configuración iOS existente, aún asociada al proyecto anterior |

Para configurar Android manualmente, registra la aplicación Android con el mismo `applicationId` del proyecto, descarga su archivo de configuración y colócalo exactamente en `android/app/google-services.json`. También puedes generar ambos archivos de Firebase con el comando FlutterFire anterior. `.env.example` contiene los nombres de las variables sin sus valores; `env.json` y `google-services.json` están excluidos de Git.

Para probar el envío de correos, habilita **Gmail API** en el proyecto de Google Cloud y configura la pantalla de consentimiento OAuth con el permiso de envío. Durante el desarrollo, agrega como usuario de prueba la cuenta de Google que será remitente; puede ser distinta de la cuenta usada para ingresar a la app. La publicación para usuarios externos requiere la verificación de Google.

Para que un inventarista pueda crear un inventario, el administrador debe registrar `inmuebles/{codigo}` en Firestore y asignar `usuarioId` al UID del inventarista. La pantalla “Nuevo inmueble” muestra los códigos de esos documentos asignados; no crea ni modifica documentos de inmuebles.

La configuración iOS de `lib/firebase_options.dart` todavía contiene identificadores del proyecto anterior `arrendamientos-butaquito`; iOS no está configurado para el proyecto nuevo ni probado. No se eliminó ni se regeneró nada de iOS. Antes de migrarla, confirma que iOS seguirá siendo una plataforma, registra su bundle ID en `arrendamientosbutaquito`, genera y prueba la nueva configuración, y solo entonces considera retirar la anterior.

Ejecuta la aplicación pasando el archivo local para que Flutter lo convierta en constantes de compilación:

```powershell
if (!(Test-Path env.json)) { Copy-Item .env.example env.json }
# Completa env.json localmente antes de ejecutar.
fvm flutter pub get
fvm flutter run --dart-define-from-file=env.json
```

## 2. Problema

Arrendamientos Butaquito lleva el registro de sus inventarios de inmuebles de forma manual, lo que genera demoras en la entrega y recepción de inmuebles. Se han perdido inventarios completos que han tenido que repetirse, lo que afecta la reputación de la empresa. Se requiere una solución que agilice el registro y modernice la forma de compartir el inventario con arrendatarios, propietarios y asesores.

## 3. Objetivos

### 3.1 Objetivo general

Digitalizar el proceso de elaboración, almacenamiento y distribución de inventarios de inmuebles de Arrendamientos Butaquito, reduciendo tiempos y evitando la pérdida de información.

### 3.2 Objetivos específicos

| ID | Objetivo específico | Situación actual | Meta |
|---|---|---|---|
| OBJ-01 | Reducir el tiempo de elaboración del inventario | 4 horas por inventario | 2 horas o menos por inventario |
| OBJ-02 | Eliminar la pérdida de inventarios | Se han perdido inventarios completos | 0 inventarios perdidos |
| OBJ-03 | Disminuir el tiempo de entrega del inventario | Se espera a que el inventario llegue físicamente a la sede | Envío inmediato por correo al finalizar |
| OBJ-04 | Garantizar la trazabilidad del inmueble | No hay registro consistente | 100 % de trazabilidad del inmueble arrendado |
| OBJ-05 | Mejorar la calidad del respaldo del inventario | Quejas de propietarios sin evidencia que las respalde o desmienta | Respaldo fotográfico de cada espacio y novedad |

## 4. Stakeholders, actores y roles

**Stakeholders** (interesados que no necesariamente usan la app): Propietario, Inquilino, Asesor.

**Actores del sistema:** Inventarista, Administrador, API de Gmail (actor externo que envía los correos).

La app tiene inicio de sesión con dos roles:

| Rol | Puede hacer | No puede hacer |
|---|---|---|
| Inventarista | Iniciar sesión, crear inventarios, registrar espacios/elementos/novedades, adjuntar fotos, guardar borradores, finalizar inventarios propios | Enviar inventarios de otros inventaristas, gestionar usuarios |
| Administrador | Iniciar sesión, consultar todos los inventarios, ver su estado y responsable, enviar inventarios finalizados por correo a propietario/inquilino/asesor | Editar el contenido de un inventario ya finalizado |

## 5. Alcance

### 5.1 Incluye

- Inicio de sesión con roles de inventarista y administrador.
- Registro de inventarios por inmueble, espacio, elemento y novedad.
- Adjuntar fotografías de evidencia.
- Guardado local del progreso y sincronización en la nube.
- Envío del inventario finalizado por correo electrónico (API de Gmail).

### 5.2 No incluye

- Aplicación web o de escritorio.
- Geolocalización del inmueble.
- Funcionamiento sin conexión a internet (offline).

## 6. Funcionalidades

- Registrar inventarios (RF-02 a RF-06).
- Consultar y finalizar inventarios (RF-07, RF-08).
- Enviar inventarios por correo (RF-09).
- Registro e inicio de sesión de usuarios (RF-01).

## 7. Requerimientos funcionales

| ID | Descripción | Rol responsable | Relacionado con |
|---|---|---|---|
| RF-01 | El sistema debe permitir iniciar sesión con correo y contraseña | Inventarista, Administrador | HU-01, CU-01 |
| RF-02 | El sistema debe permitir crear un inventario para un inmueble | Inventarista | HU-01, CU-01 |
| RF-03 | El sistema debe permitir registrar los espacios del inmueble | Inventarista | HU-02, CU-02 |
| RF-04 | El sistema debe permitir registrar novedades por espacio o elemento | Inventarista | HU-03, CU-03 |
| RF-05 | El sistema debe permitir adjuntar fotografías a un espacio o novedad | Inventarista | HU-04, CU-04 |
| RF-06 | El sistema debe permitir guardar un inventario incompleto como borrador | Inventarista | HU-05, CU-05 |
| RF-07 | El sistema debe mostrar la información pendiente de un inventario | Inventarista | HU-06, CU-06 |
| RF-08 | El sistema debe permitir finalizar un inventario solo si está completo | Inventarista | HU-07, CU-07 |
| RF-09 | El sistema debe permitir enviar un inventario finalizado por correo | Administrador | HU-11, CU-08 |
| RF-10 | El sistema debe permitir consultar el historial de inventarios y su estado | Administrador | HU-09, HU-10 |

## 8. Requerimientos no funcionales

| ID | Categoría | Descripción |
|---|---|---|
| RNF-01 | Rendimiento | Un inventario debe poder completarse en 2 horas o menos |
| RNF-02 | Disponibilidad de datos | La información registrada no debe perderse ante cierres o fallos de la app |
| RNF-03 | Seguridad | El acceso a la app requiere autenticación (Firebase Authentication) |
| RNF-04 | Compatibilidad | La app se ejecuta solo en dispositivos móviles (Android/iOS) |
| RNF-05 | Usabilidad | La interfaz debe ser simple de operar en campo, con pocos pasos por pantalla |

## 9. Reglas de negocio

| ID | Regla |
|---|---|
| RN-01 | Un inventario no se puede enviar si está incompleto |
| RN-02 | Un inventario debe corresponder a un inmueble |
| RN-03 | Un inventario debe ser realizado por un inventarista |
| RN-04 | Un inventario debe registrar el estado de los espacios que hacen parte del inmueble |
| RN-05 | Una novedad debe estar asociada al espacio o elemento donde fue encontrada |
| RN-06 | Un inventario solo se puede entregar al propietario, inquilino o asesor relacionado con el inmueble |
| RN-07 | Un inventario realizado debe conservarse como registro del estado del inmueble en el momento en que fue hecho |
| RN-08 | Un inventario no se puede considerar terminado mientras tenga información pendiente de registrar |

## 10. Modelo de datos

| Entidad | Atributo | Tipo | Descripción |
|---|---|---|---|
| Usuario | id, correo, contraseña, rol | String, String, String, Enum | Inventarista o administrador que inicia sesión |
| Inmueble | codigo, direccion | String, String | Propiedad sobre la que se hace el inventario |
| Inventario | id, codigoInmueble, idInventarista, fecha, estado | String, String, String, Date, Enum | Registro del estado del inmueble en un momento dado (RN-02, RN-03) |
| Espacio | id, idInventario, nombre | String, String, String | Habitación o zona del inmueble (RN-04) |
| Elemento | id, idEspacio, nombre, estado | String, String, String, Enum | Objeto revisado dentro de un espacio (bueno/regular/malo) |
| Novedad | id, idEspacio, descripcion | String, String, String | Daño o condición particular encontrada (RN-05) |
| Foto | id, idNovedad o idEspacio, ruta | String, String, String | Evidencia fotográfica adjunta |

```mermaid
erDiagram
    USUARIO ||--o{ INVENTARIO : realiza
    INMUEBLE ||--o{ INVENTARIO : tiene
    INVENTARIO ||--o{ ESPACIO : contiene
    ESPACIO ||--o{ ELEMENTO : contiene
    ESPACIO ||--o{ NOVEDAD : registra
    NOVEDAD ||--o{ FOTO : incluye
```

## 11. Pantallas y mapa de navegación

| ID | Pantalla | Propósito | Requerimiento relacionado |
|---|---|---|---|
| P-01 | Login | Autenticar al usuario (inventarista o administrador) | RF-01 |
| P-02 | Lista de inmuebles | Mostrar los inmuebles asignados y dar acceso a su detalle | RF-02, RF-10 |
| P-03 | Nuevo inventario | Formulario para capturar código de inmueble, fecha y tipo de inventario | RF-02 |
| P-04 | Crear inventario | Registrar espacios, estado, novedades y fotos | RF-03, RF-04, RF-05, RF-06 |
| P-05 | Detalle de inmueble | Confirmar el código de inmueble seleccionado y continuar el flujo | RF-07 |
| P-06 | Enviar inventario | Seleccionar destinatario y enviar el inventario por correo | RF-08, RF-09 |

```mermaid
flowchart TD
    P01[P-01 Login] --> P02[P-02 Lista de inmuebles]
    P02 -- toca un inmueble --> P05[P-05 Detalle de inmueble]
    P02 -- botón nuevo --> P03[P-03 Nuevo inventario]
    P03 --> P04[P-04 Crear inventario]
    P04 --> P05
    P05 --> P06[P-06 Enviar inventario]
```

El flujo de lista a detalle está en P-02 → P-05: al tocar un inmueble de la lista, su código (`codigo`) se pasa como dato a la pantalla de detalle.

## 12. Mockup

### P-01 Login

![Login](assets/img/mockups/inicio_de_sesi_n_butaquito_refined/screen.png)

### P-02 Lista de inmuebles

![Lista de inmuebles](assets/img/mockups/mis_inmuebles_butaquito_es/screen.png)

### P-04 Crear inventario

![Crear inventario](assets/img/mockups/crear_inventario_butaquito_es/screen.png)

### Detalle de espacio (parte de P-04)

![Detalle de espacio](assets/img/mockups/detalle_de_espacio_butaquito_es/screen.png)

### Resumen antes de finalizar (parte de P-05)

![Resumen de inventario](assets/img/mockups/resumen_de_inventario_butaquito_restaurada/screen.png)

### P-06 Enviar inventario

![Enviar inventario](assets/img/mockups/enviar_inventario_butaquito/screen.png)

## 13. Historias de usuario, casos de uso, restricciones y supuestos

### Historias de usuario

| ID | Rol | Historia | Requerimiento |
|---|---|---|---|
| HU-01 | Inventarista | Como inventarista quiero crear un inventario para un inmueble | RF-02 |
| HU-02 | Inventarista | Como inventarista quiero registrar los espacios del inmueble | RF-03 |
| HU-03 | Inventarista | Como inventarista quiero registrar las novedades encontradas en cada espacio | RF-04 |
| HU-04 | Inventarista | Como inventarista quiero adjuntar fotos de los espacios y novedades | RF-05 |
| HU-05 | Inventarista | Como inventarista quiero guardar un inventario aunque no esté terminado | RF-06 |
| HU-06 | Inventarista | Como inventarista quiero consultar qué información falta por registrar | RF-07 |
| HU-07 | Inventarista | Como inventarista quiero finalizar un inventario cuando esté completo | RF-08 |
| HU-08 | Administrador | Como administrador quiero evitar que se envíen inventarios incompletos | RF-08, RN-01 |
| HU-09 | Administrador | Como administrador quiero consultar los inventarios realizados | RF-10 |
| HU-10 | Administrador | Como administrador quiero identificar qué inventarista realizó cada inventario | RF-10 |
| HU-11 | Administrador | Como administrador quiero enviar un inventario terminado por correo | RF-09 |
| HU-12 | Propietario | Como propietario quiero recibir el inventario de mi inmueble | RF-09 |

### Casos de uso

**CU-01. Crear inventario** (HU-01)
- Actor: Inventarista.
- Precondición: el inmueble ya está registrado.
- Flujo: selecciona crear inventario → selecciona el inmueble → la app crea el inventario asociado → la app lo muestra para empezar a registrarlo.
- Excepción: si el inmueble ya tiene un inventario activo, la app lo informa y no permite crear otro.

**CU-02. Registrar espacios del inmueble** (HU-02)
- Actor: Inventarista.
- Precondición: ya existe un inventario creado.
- Flujo: agrega un espacio → registra su nombre → la app lo guarda asociado al inventario y permite seguir agregando espacios.
- Excepción: si falta información requerida del espacio, la app la solicita antes de guardar.

**CU-03. Registrar novedades** (HU-03)
- Actor: Inventarista.
- Precondición: existe al menos un espacio registrado.
- Flujo: selecciona un espacio → registra la novedad → la app la guarda asociada al espacio.
- Excepción: si falta la descripción, la app la solicita antes de guardar.

**CU-04. Adjuntar fotografías** (HU-04)
- Actor: Inventarista.
- Precondición: existe un espacio o novedad registrada.
- Flujo: selecciona el espacio o novedad → toma o elige una foto → la app la asocia y la guarda.
- Excepción: si la foto no carga, la app informa y permite reintentar.

**CU-05. Guardar inventario** (HU-05)
- Actor: Inventarista.
- Flujo: registra la información disponible → guarda → la app la almacena y deja el inventario disponible para continuar después.
- Excepción: si falla el guardado, la app informa al inventarista.

**CU-06. Consultar información pendiente** (HU-06)
- Actor: Inventarista.
- Precondición: el inventario está guardado pero no finalizado.
- Flujo: abre el inventario → la app revisa lo registrado → muestra lo que falta.
- Excepción: si no falta nada, la app informa que el inventario está completo.

**CU-07. Finalizar inventario** (HU-07, RN-08)
- Actor: Inventarista.
- Flujo: selecciona finalizar → la app verifica que la información esté completa → marca el inventario como finalizado.
- Excepción: si falta información, la app no permite finalizar y muestra qué falta.

**CU-08. Enviar inventario** (HU-11, RN-01, RN-06)
- Actor: Administrador.
- Precondición: el inventario ya está finalizado.
- Flujo: selecciona el inventario → selecciona el destinatario → la app verifica que esté completo → lo envía por la API de Gmail → informa el envío.
- Excepción: si está incompleto, la app no permite enviarlo.

### Restricciones

- Tecnología: Flutter y Dart, sin otro stack.
- Tiempo: las 14 semanas del curso.
- Equipo: grupos de trabajo de 3 personas.
- Plataforma: solo aplicación móvil.

### Supuestos

- El inventarista cuenta con un dispositivo móvil con cámara y conexión a internet la mayor parte del tiempo.
- El correo del destinatario (propietario, inquilino o asesor) es correcto y está activo.
- El inmueble ya existe en el sistema antes de crear un inventario sobre él.

## 14. Arquitectura técnica y navegación implementada

**Stack:** Flutter y Dart. SQLite para el progreso local. Firebase Authentication para el inicio de sesión y Firestore para la sincronización en la nube. Arquitectura por capas (interfaz, lógica, datos).

La navegación implementada usa `Navigator.push` con `MaterialPageRoute`, pasando datos por el constructor del widget destino:

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => DetalleInmueble(codigo: codigo),
  ),
);
```

| Ruta (pantalla origen → destino) | Pantalla | Dato que recibe | Pantalla siguiente |
|---|---|---|---|
| Login → Lista | P-01 → P-02 | — | P-02 |
| Lista → Detalle | P-02 → P-05 | `codigo` del inmueble tocado | P-06 |
| Lista → Nuevo inventario | P-02 → P-03 | — | P-04 |
| Nuevo inventario → Crear inventario | P-03 → P-04 | `codigoInmueble` capturado en el formulario | P-05 |
| Crear inventario → Detalle | P-04 → P-05 | `codigoInmueble` | P-06 |
| Detalle → Enviar inventario | P-05 → P-06 | `codigoInmueble` | — |

## 15. Preparación para la sustentación

Usa estas cuentas de demostración para ingresar durante la sustentación:

| Rol | Correo |
|---|---|
| Inventarista | `agente12@arrendamientosbutaquito.com` |
| Administrador | `admin123@arrendamientosbutaquito.com` |

Las contraseñas se entregan por un canal privado y no se publican en el repositorio. La cuenta de administrador debe existir en Firebase Authentication y tener un documento `usuarios/{uid}` con su correo y `rol: "administrador"`. Consulta [docs/definicion.md](docs/definicion.md) para el procedimiento y las reglas de prueba.

## 16. Aportes por integrante

Los aportes y su evidencia se contrastan con los PR y commits fusionados en GitHub:

| Integrante | Aportes principales | Evidencia |
|---|---|---|
| Juan José López Echeverri | Listado y detalle de inmuebles; conexión inicial de Firebase y autenticación de usuarios. | [PR #3](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/3), [PR #7](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/7), [commit `9afe39a`](https://github.com/Mateovh2004/arrendamientos_butaquito/commit/9afe39aa46ba42899a7ebbca62d3d9984154ba2f) |
| Mateo Vasquez Hoyos | Estilos del inicio de sesión; formulario de inventario y navegación; configuración Firebase, caché local SQLite, roles, reglas de Firestore e inmuebles asignados. | [PR #2](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/2), [PR #5](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/5), [PR #9](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/9) |
| Juan David Martínez | Pantalla de nuevo inmueble; formulario de envío; integración Gmail, modelos y pruebas del correo, preferencias y notificaciones locales. | [PR #4](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/4), [PR #6](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/6), [PR #10](https://github.com/Mateovh2004/arrendamientos_butaquito/pull/10) |

## Historial de cambios

| Versión | Fecha | Descripción |
|---|---|---|
| 1.0 | Por definir | Primera versión del documento de definición del proyecto |

## Referencias

- Documentación oficial de Flutter: https://docs.flutter.dev
- Documentación oficial de Firebase Authentication: https://firebase.google.com/docs/auth
- Documentación de la API de Gmail: https://developers.google.com/gmail/api

## Declaración de uso de inteligencia artificial

Se utilizó Google Stitch para el desarrollo visual de las pantallas (mockups) y su navegación.
El contenido sustantivo (problema, objetivos, reglas de negocio, historias y casos de uso) fue definido por el equipo, también se uso IA para el manejo de errores, y guia para los pasos a seguir, además de la refactorización de las carpetas

