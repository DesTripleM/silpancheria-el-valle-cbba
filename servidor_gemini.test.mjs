import assert from 'node:assert/strict';
import { afterEach, test } from 'node:test';

import { crearServidorGemini } from './servidor_gemini.mjs';

const servidores = [];

afterEach(async () => {
  await Promise.all(
    servidores.splice(0).map(
      (servidor) =>
        new Promise((resolver, rechazar) => {
          servidor.close((error) => (error ? rechazar(error) : resolver()));
        }),
    ),
  );
});

async function iniciarServidor(cliente) {
  const servidor = crearServidorGemini({
    claveApiGemini: 'clave-solo-para-prueba',
    cliente,
  });
  servidores.push(servidor);
  await new Promise((resolver) =>
    servidor.listen(0, '127.0.0.1', resolver),
  );
  return `http://127.0.0.1:${servidor.address().port}/api/interactions`;
}

test('el proxy aplica CORS local y envia a Gemini un formato fijo', async () => {
  let solicitudRecibida;
  const url = await iniciarServidor({
    interactions: {
      create: async (solicitud) => {
        solicitudRecibida = solicitud;
        return { steps: [{ type: 'model_output', content: [] }] };
      },
    },
  });

  const respuesta = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Origin: 'http://localhost:60406',
    },
    body: JSON.stringify({ input: 'contexto operativo' }),
  });
  const resultado = await respuesta.json();

  assert.equal(respuesta.status, 200);
  assert.equal(
    respuesta.headers.get('access-control-allow-origin'),
    'http://localhost:60406',
  );
  assert.equal(solicitudRecibida.model, 'gemini-4-hydrogen');
  assert.equal(solicitudRecibida.input, 'contexto operativo');
  assert.equal(solicitudRecibida.store, false);
  assert.equal(solicitudRecibida.response_format.mime_type, 'application/json');
  assert.deepEqual(resultado.steps[0].content, []);
});

test('el proxy rechaza origenes externos y cuerpos sin input', async () => {
  const url = await iniciarServidor({
    interactions: { create: async () => ({}) },
  });

  const origenExterno = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Origin: 'https://sitio-externo.example',
    },
    body: JSON.stringify({ input: 'no debe llegar a Gemini' }),
  });
  assert.equal(origenExterno.status, 403);

  const sinInput = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({}),
  });
  assert.equal(sinInput.status, 400);
});

test('el proxy permite respuestas de texto libre en modo chat', async () => {
  let solicitudRecibida;
  const url = await iniciarServidor({
    interactions: {
      create: async (solicitud) => {
        solicitudRecibida = solicitud;
        return { output_text: 'Respuesta conversacional' };
      },
    },
  });

  const respuesta = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ modo: 'chat', input: 'pregunta contextualizada' }),
  });

  assert.equal(respuesta.status, 200);
  assert.equal(solicitudRecibida.model, 'gemini-4-hydrogen');
  assert.equal(solicitudRecibida.input, 'pregunta contextualizada');
  assert.equal(solicitudRecibida.store, false);
  assert.equal(solicitudRecibida.response_format, undefined);
});

test('el proxy usa Gemini Flash si Hydrogen devuelve 503', async () => {
  const modelosSolicitados = [];
  const url = await iniciarServidor({
    interactions: {
      create: async ({ model }) => {
        modelosSolicitados.push(model);
        if (model === 'gemini-4-hydrogen') {
          throw Object.assign(new Error('503 modelo ocupado'), {
            status: 503,
          });
        }
        return { output_text: '{"titulo":"Recomendacion de prueba"}' };
      },
    },
  });

  const respuesta = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ input: 'contexto operativo' }),
  });

  assert.equal(respuesta.status, 200);
  assert.deepEqual(modelosSolicitados, [
    'gemini-4-hydrogen',
    'gemini-3.8-flash',
  ]);
});
