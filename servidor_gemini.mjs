import { createServer } from 'node:http';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { GoogleGenAI } from '@google/genai';

const modeloGemini = 'gemini-4-hydrogen';
const modeloGeminiAlternativo = 'gemini-3.8-flash';
const rutaInteracciones = '/api/interactions';
const tamanoMaximoSolicitud = 64 * 1024;
const tiempoEsperaGemini = 30000;
const esquemaRespuesta = {
  type: 'object',
  properties: {
    titulo: { type: 'string' },
    analisisImpacto: { type: 'string' },
    planComprasSugerido: { type: 'string' },
    ajustePreciosSugerido: { type: 'string' },
    comparacionReglaTradicional: { type: 'string' },
  },
  required: [
    'titulo',
    'analisisImpacto',
    'planComprasSugerido',
    'ajustePreciosSugerido',
    'comparacionReglaTradicional',
  ],
};

function esOrigenLocal(origen) {
  try {
    const url = new URL(origen);
    return (
      url.protocol === 'http:' &&
      (url.hostname === 'localhost' || url.hostname === '127.0.0.1')
    );
  } catch {
    return false;
  }
}

function responderJson(respuesta, codigo, datos) {
  respuesta.writeHead(codigo, { 'Content-Type': 'application/json' });
  respuesta.end(JSON.stringify(datos));
}

async function leerJson(solicitud) {
  const fragmentos = [];
  let bytesRecibidos = 0;

  for await (const fragmento of solicitud) {
    bytesRecibidos += fragmento.length;
    if (bytesRecibidos > tamanoMaximoSolicitud) {
      const error = new Error('La solicitud excede el limite permitido.');
      error.codigoHttp = 413;
      throw error;
    }
    fragmentos.push(fragmento);
  }

  try {
    return JSON.parse(Buffer.concat(fragmentos).toString('utf8'));
  } catch {
    const error = new Error('El cuerpo debe ser JSON valido.');
    error.codigoHttp = 400;
    throw error;
  }
}

export function crearServidorGemini({
  claveApiGemini = process.env.GEMINI_API_KEY,
  cliente,
} = {}) {
  if (!cliente && !claveApiGemini?.trim()) {
    throw new Error('Configura GEMINI_API_KEY antes de iniciar el proxy.');
  }

  const clienteGemini =
    cliente ??
    new GoogleGenAI({
      apiKey: claveApiGemini,
      httpOptions: {
        headers: { 'Api-Revision': '2026-05-20' },
        timeout: tiempoEsperaGemini,
      },
    });

  return createServer((solicitud, respuesta) => {
    void manejarSolicitud(solicitud, respuesta, clienteGemini);
  });
}

async function manejarSolicitud(solicitud, respuesta, clienteGemini) {
  const origen = solicitud.headers.origin;
  if (origen && !esOrigenLocal(origen)) {
    responderJson(respuesta, 403, { error: 'Origen no permitido.' });
    return;
  }

  if (origen) {
    respuesta.setHeader('Access-Control-Allow-Origin', origen);
    respuesta.setHeader('Vary', 'Origin');
  }

  if (solicitud.method === 'OPTIONS') {
    respuesta.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
    respuesta.setHeader('Access-Control-Allow-Headers', 'Content-Type');
    respuesta.writeHead(204);
    respuesta.end();
    return;
  }

  if (
    solicitud.method !== 'POST' ||
    solicitud.url?.split('?')[0] !== rutaInteracciones
  ) {
    responderJson(respuesta, 404, { error: 'Ruta no encontrada.' });
    return;
  }

  try {
    const datos = await leerJson(solicitud);
    if (typeof datos.input !== 'string' || datos.input.length === 0) {
      responderJson(respuesta, 400, { error: 'Falta el campo input.' });
      return;
    }
    const modo = datos.modo ?? 'analisis';
    if (modo !== 'analisis' && modo !== 'chat') {
      responderJson(respuesta, 400, { error: 'Modo de consulta no válido.' });
      return;
    }

    const parametros = {
      input: datos.input,
      ...(modo === 'chat'
        ? {}
        : {
            response_format: {
              type: 'text',
              mime_type: 'application/json',
              schema: esquemaRespuesta,
            },
          }),
      store: false,
    };
    let interaccion;
    try {
      interaccion = await clienteGemini.interactions.create({
        ...parametros,
        model: modeloGemini,
      });
    } catch (error) {
      const codigoGemini = obtenerCodigoHttp(error);
      if (codigoGemini !== 429 && codigoGemini !== 503) {
        throw error;
      }

      console.warn(
        `Gemini respondio HTTP ${codigoGemini} para ${modeloGemini}; ` +
          `se intentara ${modeloGeminiAlternativo}.`,
      );
      interaccion = await clienteGemini.interactions.create({
        ...parametros,
        model: modeloGeminiAlternativo,
      });
    }

    responderJson(respuesta, 200, interaccion);
  } catch (error) {
    const codigoHttp = Number.isInteger(error.codigoHttp)
      ? error.codigoHttp
      : (obtenerCodigoHttp(error) ?? 502);
    console.error(
      `Fallo del proxy Gemini (HTTP ${codigoHttp}): ${error.message}`,
    );
    responderJson(respuesta, codigoHttp, {
      error:
        codigoHttp === 502
          ? 'Gemini no pudo completar la solicitud.'
          : error.message,
    });
  }
}

function obtenerCodigoHttp(error) {
  const codigo = Number(error?.status ?? error?.statusCode);
  if (Number.isInteger(codigo)) {
    return codigo;
  }
  const coincidencia = String(error?.message ?? '').match(
    /\b(400|401|403|404|408|429|500|502|503|504)\b/,
  );
  return coincidencia ? Number(coincidencia[1]) : null;
}

const rutaArchivoActual = fileURLToPath(import.meta.url);
if (process.argv[1] && resolve(process.argv[1]) === rutaArchivoActual) {
  const puerto = Number(process.env.GEMINI_PROXY_PORT ?? 8787);
  const servidor = crearServidorGemini();
  servidor.listen(puerto, '127.0.0.1', () => {
    console.log(`Proxy Gemini local listo en http://127.0.0.1:${puerto}`);
  });
}
