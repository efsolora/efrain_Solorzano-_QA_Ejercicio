import { test, expect, request } from '@playwright/test';

test('Un turno pendiente puede confirmarse y su estado cambia a Confirmado', async () => {
  //
  // ───────────────────────────────────────────
  // 1. SETUP → Login + creación de un turno pendiente
  // ───────────────────────────────────────────
  //

  const baseURL = process.env.BASE_URL ?? 'https://api.qa.ejemplo.com';

  // 1.1 Login → obtener token
  const anon = await request.newContext({ baseURL });
  const loginRes = await anon.post('/auth/login', {
    data: { username: 'test-user', password: 'test-pass' }
  });
  expect(loginRes.ok()).toBeTruthy();

  const { token, user } = await loginRes.json();
  expect(token).toBeTruthy();

  // 1.2 Crear contexto autenticado
  const api = await request.newContext({
    baseURL,
    extraHTTPHeaders: { Authorization: `Bearer ${token}` }
  });

  // 1.3 Crear turno PENDIENTE (status = Created / Open)
  const shiftRes = await api.post('/shifts', {
    data: {
      driverId: user.id,
      startTime: new Date(Date.now() + 3600_000).toISOString(),
      endTime: new Date(Date.now() + 7200_000).toISOString()
    }
  });

  expect(shiftRes.ok()).toBeTruthy();
  const shift = await shiftRes.json();
  expect(['Created', 'Open', 'Pending']).toContain(shift.status);

  //
  // ───────────────────────────────────────────
  // 2. ACCIÓN → Confirmar el turno
  // ───────────────────────────────────────────
  //

  const confirmRes = await api.post(`/shifts/${shift.id}/confirm`);
  expect([200, 204]).toContain(confirmRes.status());

  // Si el endpoint devuelve cuerpo (200)
  if (confirmRes.status() === 200) {
    const body = await confirmRes.json();
    expect(body.status.toLowerCase()).toContain('confirm');
  }

  //
  // ───────────────────────────────────────────
  // 3. ASSERTS → Validar persistencia real
  // ───────────────────────────────────────────
  //

  const getRes = await api.get(`/shifts/${shift.id}`);
  expect(getRes.ok()).toBeTruthy();
  const updated = await getRes.json();

  // Asertos finales
  expect(updated.status).toBe('Confirmed'); // o que contenga “Confirm”
  expect(Date.parse(updated.confirmedAt)).not.toBeNaN();

  //
  // (Opcional) Cleanup
  //
  await api.delete(`/shifts/${shift.id}`).catch(() => {});
});

