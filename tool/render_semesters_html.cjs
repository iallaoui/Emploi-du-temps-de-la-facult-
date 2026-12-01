const fs = require('node:fs');

const days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi'];
const slots = ['8h–10h', '10h–12h', '14h–16h', '16h–18h'];
const source = fs.readFileSync(process.argv[2], 'utf8');
const escape = (text) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
const cells = (line) => line.split('|').slice(1, -1).map((cell) => cell.trim());

const pages = source.split(/^## /m).slice(1).flatMap((period) => {
  const [name, ...sections] = period.split(/^### /m);
  const season = name.trim();
  return sections.map((section) => {
    const [heading, ...lines] = section.trim().split('\n');
    const semester = heading.match(/^(.+) · (S\d)$/);
    if (!semester) {
      const rows = lines.filter((line) => line.startsWith('| Prof. ')).map((line) => {
        const [professor, modules] = cells(line);
        const columns = modules.split(' · ').map((module) => `<td>${escape(module)}</td>`);
        return `<tr><th scope="row">${escape(professor)}</th>${columns.join('')}</tr>`;
      });
      return {
        heading: 'Répartition des professeurs',
        label: `${season} · ${rows.length} professeurs`,
        content: `<table class="assignments"><thead><tr><th>Professeur</th><th>Premier module</th><th>Deuxième module</th></tr></thead><tbody>${rows.join('')}</tbody></table>`,
      };
    }

    const entries = lines.filter((line) => days.some((day) => line.startsWith(`| ${day} |`))).map(cells);
    const rows = slots.map((slot) => {
      const columns = days.map((day) => {
        const sessions = entries.filter(([entryDay, time]) => entryDay === day && time === slot);
        if (sessions.length === 0) return '<td class="free">–</td>';
        const cards = sessions.map(([, time, type, audience, module, room, professor]) => {
          const group = audience.includes(' + ')
            ? audience.split(' + ').map((cohort) => cohort.split('-')[0]).join(' + ')
            : audience.match(/-G\d+$/)?.[0].slice(1) ?? 'Tous les groupes';
          const details = [room, professor].filter(Boolean).map(escape).join(' · ');
          return `<article class="${escape(type)}"><div class="type">${escape(type)} · ${escape(group)}</div><strong>${escape(module)}</strong><div class="details"><b>${escape(time)}</b> · ${details}</div></article>`;
        });
        return `<td>${cards.join('')}</td>`;
      });
      return `<tr><th scope="row">${slot}</th>${columns.join('')}</tr>`;
    });

    return {
      heading: semester[1],
      label: `${season} · ${semester[2]}`,
      content: `<table class="grid"><colgroup><col class="hours"><col span="5"></colgroup><thead><tr><th>Horaire</th>${days.map((day) => `<th scope="col">${day}</th>`).join('')}</tr></thead><tbody>${rows.join('')}</tbody></table>`,
      note: 'Chaque carte couvre 2 heures. Dans une même case, G1 et G2 se déroulent en parallèle.',
    };
  });
});

const body = pages.map(({ heading, label, content, note }, index) => `<section>
  <header><div><div class="eyebrow">Emplois du temps hebdomadaires</div><h1>${escape(heading)}</h1></div><aside>${escape(label)}</aside></header>
  ${content}<footer><span>${escape(note ?? 'Faculté des sciences d’Oujda · Données fictives de démonstration')}</span><span>${index + 1} / ${pages.length}</span></footer>
</section>`).join('');

process.stdout.write(`<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Emplois du temps des six semestres</title><style>
  @page { size: A4 landscape; margin: 12mm; }
  * { box-sizing: border-box; }
  body { margin: 0; color: #142d44; font: 10pt 'DejaVu Sans', sans-serif; print-color-adjust: exact; }
  section + section { break-before: page; }
  header { display: flex; align-items: flex-end; justify-content: space-between; border-top: 1.8mm solid #194c65; padding: 4mm 0 5mm; }
  .eyebrow, aside { color: #194c65; font-weight: bold; }
  h1 { margin: 1mm 0 0; font-size: 23pt; }
  table { width: 100%; table-layout: fixed; border-collapse: collapse; }
  th, td { border: .25mm solid #b4c4d2; text-align: left; }
  thead th { padding: 2.7mm; background: #194c65; color: white; }
  tbody th { padding: 2mm; background: #eef3f7; white-space: nowrap; }
  tr { break-inside: avoid; }
  .hours { width: 24mm; }
  .grid tbody tr { height: 25mm; }
  .grid td { vertical-align: top; padding: 1.2mm; }
  .grid .free { vertical-align: middle; text-align: center; color: #627786; background: #fafbfd; }
  article { padding: 1.3mm 1.7mm; background: #eaf3fb; line-height: 1.2; }
  article + article { margin-top: 1.1mm; }
  article.TP { background: #e5f3ea; }
  article.TD { background: #f2eafa; }
  article strong { display: block; font-size: 8.8pt; }
  .type { font-size: 7.5pt; font-weight: bold; margin-bottom: .7mm; }
  .details { font-size: 7.5pt; color: #394e61; margin-top: .6mm; }
  .assignments thead th:first-child { width: 35mm; }
  .assignments td { padding: 2.3mm 3mm; }
  .assignments tr:nth-child(even) td { background: #f5f8fa; }
  footer { display: flex; justify-content: space-between; border-top: .25mm solid #b4c4d2; padding-top: 2mm; margin-top: 4mm; color: #425969; font-size: 8pt; }
</style></head><body>${body}</body></html>`);
