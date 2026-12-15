const url = process.env.SUPABASE_URL;
const secret = process.env.SUPABASE_SECRET_KEY;
if (!url || !secret) throw new Error('Définir SUPABASE_URL et SUPABASE_SECRET_KEY.');

const passwords = JSON.parse(process.env.DEMO_STUDENT_PASSWORDS ?? '[]');
const limitIndex = process.argv.indexOf('--limit');
const limit = Number(limitIndex >= 0 ? process.argv[limitIndex + 1] : 24);

async function create(email, password, role) {
  const response = await fetch(`${url}/auth/v1/admin/users`, {
    method: 'POST',
    headers: { apikey: secret, Authorization: `Bearer ${secret}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, email_confirm: true, app_metadata: { role } }),
  });
  const body = await response.json();
  if (!response.ok && !String(body.msg ?? body.message).toLowerCase().includes('already')) {
    throw new Error(`${email}: ${body.msg ?? body.message}`);
  }
  return response.ok ? 'créé' : 'déjà présent';
}

if (!Array.isArray(passwords) || passwords.length < limit ||
    passwords.slice(0, limit).some(value => typeof value !== 'string' || !value)) {
  throw new Error('Définir DEMO_STUDENT_PASSWORDS avec un tableau JSON de mots de passe pour les comptes à créer.');
}

for (let number = 1; number <= limit; number++) {
  const email = `${26000000 + number}@etudiant.faculte.demo`;
  const password = passwords[number - 1];
  console.log(`${email}: ${await create(email, password, 'student')}`);
}
