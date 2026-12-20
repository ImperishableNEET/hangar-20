const statusLine = document.querySelector('#status');
const launch = document.querySelector('#launch');
const program = document.querySelector('#program');
const drop = document.querySelector('#drop');
let launched = false;

function boot(url) {
  if (launched) {
    statusLine.textContent = 'Reload this page to start another program.';
    return;
  }
  launched = true;
  launch.disabled = true;
  statusLine.textContent = 'Loading the VICE emulator…';
  document.querySelector('#game').replaceChildren();
  Object.assign(window, {
    EJS_player: '#game',
    EJS_core: 'vic20',
    EJS_gameUrl: url,
    EJS_gameName: 'Hangar 20',
    EJS_pathtodata: 'https://cdn.emulatorjs.org/stable/data/',
    EJS_defaultOptions: {
      vice_vic20_model: 'VIC20 PAL',
      vice_vic20_memory_expansions: '35kB',
    },
    EJS_startOnLoaded: true,
    EJS_onGameStart: () => {
      statusLine.textContent = 'Click the game, then press Space to start.';
    },
  });
  const loader = document.createElement('script');
  loader.src = window.EJS_pathtodata + 'loader.js';
  loader.onerror = () => {
    statusLine.textContent = 'The emulator could not load. Reload to retry or use the download in VICE.';
  };
  document.body.append(loader);
}

function openLocal(file) {
  if (!file) return;
  if (!/\.prg$/i.test(file.name) || file.size < 4 || file.size > 65538) {
    statusLine.textContent = 'Choose a compatible VIC-20 .prg file.';
    return;
  }
  boot(URL.createObjectURL(file));
}

launch.addEventListener('click', () => boot('media/hangar20-test-range.prg'));
program.addEventListener('change', () => openLocal(program.files[0]));
drop.addEventListener('dragover', (event) => {
  event.preventDefault();
  drop.classList.add('active');
});
drop.addEventListener('dragleave', () => drop.classList.remove('active'));
drop.addEventListener('drop', (event) => {
  event.preventDefault();
  drop.classList.remove('active');
  openLocal(event.dataTransfer.files[0]);
});
