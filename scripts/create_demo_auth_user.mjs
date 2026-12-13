#!/usr/bin/env node

const url = process.env.SUPABASE_URL;
const secret = process.env.SUPABASE_SECRET_KEY;
if (!url || !secret) {
  throw new Error('Définir SUPABASE_URL et SUPABASE_SECRET_KEY.');
}

const args = process.argv.slice(2);
const read = (name, fallback) => {
  const index = args.indexOf(`--${name}`);
  return index >= 0 ? args[index + 1] : fallback;
};

const email = read('email');
const password = read('password');
const role = read('role', email === 'admin@faculte.demo' ? 'generator' : undefined);
if (!email || !password || !role) {
  throw new Error('--email, --password et --role sont requis.');
}

const response = await fetch(`${url}/auth/v1/admin/users`, {
  method: 'POST',
  headers: {
    apikey: secret,
    Authorization: `Bearer ${secret}`,
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({
    email,
    password,
    email_confirm: true,
    app_metadata: { role },
  }),
});

const body = await response.json();
if (!response.ok) {
  if (body.msg?.toLowerCase().includes('already')) {
    console.log(`${email} existe déjà.`);
    process.exit(0);
  }
  throw new Error(body.msg ?? body.message ?? `Erreur HTTP ${response.status}`);
}
console.log(`Créé: ${body.email} · role=${role}`);
