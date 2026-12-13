const url = process.env.SUPABASE_URL;
const secret = process.env.SUPABASE_SECRET_KEY;
if (!url || !secret) throw new Error('Définir SUPABASE_URL et SUPABASE_SECRET_KEY.');

const limitIndex = process.argv.indexOf('--limit');
const limit = Number(limitIndex >= 0 ? process.argv[limitIndex + 1] : 13);

for (let number = 1; number <= limit; number++) {
  const email = `enseignant${String(number).padStart(2, '0')}@faculte.demo`;
  const password = process.env.DEMO_PASSWORD;
  if (!password) throw new Error('DEMO_PASSWORD requis');
  const response = await fetch(`${url}/auth/v1/admin/users`, {
    method: 'POST',
    headers: { apikey: secret, Authorization: `Bearer ${secret}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, email_confirm: true, app_metadata: { role: 'professor' } }),
  });
  const body = await response.json();
  if (!response.ok && !String(body.msg ?? body.message).toLowerCase().includes('already')) {
    throw new Error(`${email}: ${body.msg ?? body.message}`);
  }
  console.log(`${email}: ${response.ok ? 'créé' : 'déjà présent'}`);
}
