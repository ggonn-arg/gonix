'use strict';

const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const output = path.join(root, 'docs', 'chat-catalog.js');
const readmePath = path.join(root, 'README.md');
const read = (relative) => JSON.parse(fs.readFileSync(path.join(root, relative), 'utf8').replace(/^\uFEFF/, ''));

const categories = ['privacidad', 'sistema', 'rendimiento', 'avanzado'];
const tweaks = categories.flatMap((category) =>
  read('tweaks/' + category + '.json').map(({ id, nombre, descripcion, riesgo, requiere }) =>
    ({ id, nombre, descripcion, categoria: category, riesgo, requiere: requiere || null })));
const tweakIds = new Set(tweaks.map(({ id }) => id));
if (tweakIds.size !== tweaks.length) throw new Error('IDs de ajustes duplicados');

const profiles = fs.readdirSync(path.join(root, 'profiles')).filter((name) => name.endsWith('.json')).sort()
  .map((name) => {
    const { nombre, descripcion, tweaks } = read('profiles/' + name);
    for (const id of tweaks) {
      if (!tweakIds.has(id)) throw new Error(name + ': ajuste desconocido ' + id);
    }
    return { id: path.basename(name, '.json'), nombre, descripcion, tweaks };
  });

const apps = read('tweaks/apps.json').flatMap(({ categoria, apps }) =>
  apps.map(({ id, nombre }) => ({ id, nombre, categoria })));
const source = '// Generado por tools/build-chat-catalog.cjs a partir de tweaks/ y profiles/.\n'
  + 'window.gonixChatCatalog = ' + JSON.stringify({ tweaks, profiles, apps }, null, 2) + ';\n';
const readme = fs.readFileSync(readmePath, 'utf8');
const updatedReadme = readme
  .replace(/(\*\*Elegir ajustes manualmente\*\* \| )\d+(?= ajustes)/, (_, label) => label + tweaks.length)
  .replace(/(\*\*Administrar aplicaciones\*\* \| Instala )\d+(?= programas)/, (_, label) => label + apps.length);

if (process.argv.includes('--check')) {
  if (fs.readFileSync(output, 'utf8').replace(/\r\n/g, '\n') !== source) {
    throw new Error('Catálogo desactualizado. Ejecutá node tools/build-chat-catalog.cjs');
  }
  if (readme !== updatedReadme) throw new Error('Las cantidades del README no coinciden con el catálogo.');
} else {
  fs.writeFileSync(output, source, 'utf8');
  if (readme !== updatedReadme) fs.writeFileSync(readmePath, updatedReadme, 'utf8');
}
console.log('Catálogo del chat: ' + tweaks.length + ' ajustes y ' + profiles.length + ' perfiles y ' + apps.length + ' aplicaciones.');
