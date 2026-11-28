# Silpanchería El Valle — Gestión Inteligente Gastronómica

Aplicación para operar una silpanchería en Cochabamba: catálogo y pedidos, flujo de Cocina y Barra, control de inventario y costos, y asistencia operativa con chat Gemini y consultas offline.

La solución separa las reglas que deben ser exactas y repetibles —consumo de recetas, existencias, costos y márgenes— de la generación de recomendaciones en lenguaje natural. La IA complementa el análisis; no reemplaza los cálculos del sistema ni la aprobación del administrador.

## Arquitectura

```text
lib/
├── nucleo/          Tema estilo Apple (Cupertino-first híbrido, light/dark), constantes y utilidades
├── dominio/         Entidades y contratos Dart puros, sin dependencias de Flutter
├── datos/           Datos semilla oficiales e integración HTTP con el proxy
└── presentacion/    Controlador de estado, componentes y módulos operativos
servidor_gemini.mjs  Proxy local Node.js; conserva la clave fuera del navegador
```

- **Núcleo:** paleta **Apple Health / Salud** (`systemPink` + colores por categoría + sistema Apple, `AppleHealthPalette`), iconos **SF Symbols** (`AppleIcons`/`CupertinoIcons`), fuente del sistema (SF Pro), movimiento spring estilo Apple, temas claro/oscuro y configuración de API.
- **Dominio:** entidades de insumos, recetas, menú, pedidos, mermas e historial; el contrato de IA expresa la operación sin conocer su transporte.
- **Datos:** catálogo inicial del caso de estudio y servicio híbrido que llama al proxy local. El proxy Node.js usa `@google/genai` para invocar Interactions API y mantiene la clave fuera del navegador.
- **Presentación:** controlador `ChangeNotifier` y pantallas bilingües para Mesero/Caja, Cocina/Barra y Administración.

El catálogo, inventario, historial de precios y mermas cargan con sus datos iniciales; los pedidos arrancan vacíos para que ventas y comandas comiencen en cero. El costo de cada plato se calcula sumando `cantidad × costoUnitario` de cada ingrediente. El registro de pedidos descuenta existencias y aplica la regla de envases para llevar. Estas operaciones son deterministas. Gemini recibe el contexto operativo para generar el diagnóstico y sostener una conversación contextual; sin conexión, el administrador tiene tres análisis locales sobre los mismos datos.

Desde Administración se pueden crear y editar insumos, consultar su historial de costos y eliminar únicamente los que no estén referenciados por una receta. El editor de recetas permite ajustar cantidades y convertir unidades de entrada a la unidad base del insumo; costos y márgenes se recalculan al guardar los cambios.

## Requisitos

- Flutter SDK instalado y disponible en `PATH`.
- Google Chrome para ejecutar la versión Web.
- Node.js 22 o superior y npm para el proxy local.
- Acceso a Internet y una clave válida de Gemini solo para probar el modo en línea. Sin ella, la aplicación usa el motor local.

## Instalar, ejecutar y probar

Instala dependencias una vez desde la raíz:

```bash
flutter pub get
npm ci
flutter test
npm run test:proxy
```

Para probar Gemini en local, abre dos terminales en la raíz del proyecto. En la primera inicia el proxy con la clave disponible solo en el proceso Node:

```powershell
$env:GEMINI_API_KEY = "TU_CLAVE"
npm run gemini:proxy
```

En la segunda terminal ejecuta Flutter:

```bash
flutter run -d chrome
```

El navegador llama al proxy local en `127.0.0.1:8787`, y el proxy hace la solicitud de servidor a servidor a Gemini. Así se evita el bloqueo CORS del navegador y la clave no se compila dentro de Flutter Web. El proxy está limitado a loopback y orígenes locales; para producción debe desplegarse como backend protegido con autenticación y controles de uso.

La suite incluye el arranque sin pedidos, el caso práctico, el consumo de inventario y envases, chat Gemini, las tres consultas offline, aprobación humana, navegación bilingüe y pruebas de CORS/modo chat del proxy.

## Caso práctico oficial

El caso práctico oficial se reproduce mediante operaciones de usuario: actualizar INS-01 a Bs 0,0560/g y registrar sucesivamente PED-101, PED-102 y PED-103 con sus modalidades y productos definidos en `test/caso_practico_silpancheria_test.dart`. El resultado validado por pruebas es:

| Indicador | Resultado |
|---|---:|
| Stock de carne INS-01 | 440 g, en alerta |
| Stock de naranja INS-11 | 500 g, en alerta |
| Stock de soda INS-12 | 44 unidades, sin alerta |
| Stock de envases INS-13 | 92 unidades |
| Costo PROD-01 / PROD-02 / PROD-03 | Bs 12,52 / Bs 17,00 / Bs 10,43 |
| Margen bruto PROD-01 / PROD-02 / PROD-03 | 55,3 % / 51,4 % / 52,6 % |

## Asistente de IA híbrido

- **En línea:** el análisis inicial abre un chat contextual con Gemini (`gemini-4-hydrogen`). El historial contiene el diagnóstico y las preguntas/respuestas del administrador; el modelo recibe el estado actual de inventario, proveedores, recetas, pedidos, precios y mermas. Las recomendaciones requieren aprobación humana y no ejecutan compras.
- **Sin conexión o sin clave válida:** aparecen tres consultas calculadas localmente: **Visión Futura** (alzas de precios, mermas, ingredientes costosos y riesgo de reposición), **Estado Actual** (auditoría de costos y pérdidas, márgenes y rentabilidad) e **Historia** (dashboard financiero/operativo y veredicto ejecutivo).
- **Cálculos deterministas:** costos, ventas, márgenes y pérdidas se calculan en la aplicación. La IA interpreta los datos; no puede cambiar cantidades, precios ni reglas contables.

## Uso responsable de datos e IA

- [x] **Fuentes identificadas:** datos semilla del caso de estudio oficial, menú, recetas, existencias, historial de precios y mermas; los pedidos reales se registran durante la operación.
- [x] **Privacidad:** el MVP no solicita nombres, teléfonos, direcciones ni datos personales sensibles. Los pedidos usan identificadores operativos y modalidad de atención.
- [x] **Grounding con datos estructurados:** diagnóstico y chat reciben inventario actual, alertas, recetas, pedidos, precios y mermas. El diagnóstico inicial usa un esquema JSON; las respuestas del chat son texto libre y contextual.
- [x] **Mitigación de errores generativos:** el inventario y los márgenes se calculan localmente con reglas explícitas. Una respuesta malformada, un error HTTP o un timeout activan el modo offline.
- [x] **Supervisión humana (*Human-in-the-loop*):** la recomendación se crea como no aprobada. Solo el administrador puede marcarla aprobada; esa acción no realiza por sí sola una compra externa.
- [x] **Gestión de credenciales:** no se incluye una clave real en el repositorio. La clave de Gemini en una app cliente no puede considerarse secreta; producción requiere un backend protegido.

## Viabilidad y sostenibilidad

La consulta a Gemini es explícita, no se ejecuta por cada cambio de pantalla. El contexto semilla contiene 13 insumos, 5 productos, cero pedidos iniciales, 6 registros de merma y 9 precios históricos. Como estimación de diseño, una consulta debería mantenerse en el orden de unos pocos miles de tokens de entrada; el consumo real depende del tamaño de los datos operativos y de la conversación.

El servicio permite hasta 35 segundos para la respuesta de Gemini. Primero intenta `gemini-4-hydrogen`; si ese modelo devuelve HTTP 429 o 503 por límite temporal de uso, el proxy reintenta con `gemini-3.8-flash`. Si falla la red, no hay clave válida o ambos modelos no están disponibles, la aplicación muestra las tres consultas analíticas locales sin bloquear la operación.

## Declaración transparente de herramientas de IA utilizadas

- **Gemini:** apoyo en el diseño de la arquitectura funcional y en la elaboración de instrucciones para el análisis operativo.
- **GitHub Copilot en VS Code:** asistencia de desarrollo para implementar controlador, pantallas, pruebas y documentación.
- **Gemini API (`gemini-4-hydrogen`, con alternativa `gemini-3.8-flash` ante saturación):** integración en la aplicación para diagnóstico operativo inicial y chat con inventario, recetas, precios, pedidos y mermas. Las consultas locales permanecen disponibles como alternativa.
