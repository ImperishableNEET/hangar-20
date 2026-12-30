const statusLine = document.querySelector('#status');
const launch = document.querySelector('#launch');
const program = document.querySelector('#program');
const drop = document.querySelector('#drop');
let launched = false;

const edition = document.querySelector('#edition');
const save = document.querySelector('#save');
let building = false;

function boot(url, memory = '35kB') {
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
      keyboardInput: 'enabled',
      vice_vic20_model: 'VIC20 PAL',
      vice_vic20_memory_expansions: memory,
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
  if (!file || building || launched) return;
  if (/\.wad$/i.test(file.name)) {
    program.value = '';
    if (file.size !== 12408292) {
      statusLine.textContent = 'Choose the 12,408,292-byte Ultimate Doom IWAD.';
      return;
    }
    const worker = new Worker('build/worker.js?v=031');
    const selected = edition.value;
    building = true;
    launch.disabled = program.disabled = edition.disabled = true;
    statusLine.textContent = 'Checking the local WAD...';
    function finish() {
      worker.terminate();
      building = false;
      launch.disabled = program.disabled = edition.disabled = false;
    }
    worker.onerror = () => {
      finish();
      statusLine.textContent = 'Builder failed to load. Check your connection and try again.';
    };
    worker.onmessage = ({data}) => {
      if (data.status) {
        statusLine.textContent = data.status;
        return;
      }
      finish();
      if (data.error) {
        statusLine.textContent = data.error.trim().split('\n').pop();
        return;
      }
      const url = URL.createObjectURL(new Blob([data.bytes]));
      save.href = URL.createObjectURL(new Blob([data.bytes]));
      save.download = 'Hangar20-' + selected + '.prg';
      save.hidden = false;
      boot(url, selected === 'classic' ? '16kB' : '35kB');
      document.querySelector('#stage').scrollIntoView({block: 'center'});
    };
    worker.postMessage({file, edition: selected});
    return;
  }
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
