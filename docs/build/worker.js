const runtime = 'https://cdn.jsdelivr.net/pyodide/v0.27.7/full/';
self.onmessage = async ({data: {file, edition}}) => {
  try {
    const wad = await file.arrayBuffer();
    const digest = await crypto.subtle.digest('SHA-256', wad);
    const hex = Array.from(new Uint8Array(digest), n => n.toString(16).padStart(2, '0')).join('');
    if (hex !== '6fdf361847b46228cfebd9f3af09cd844282ac75f3edbb61ca4cb27103ce2e7f') {
      throw Error('Use the supported 12,408,292-byte Ultimate Doom IWAD. This file has a different checksum.');
    }
    postMessage({status: 'Starting the local builder. The first run downloads Python and image tools…'});
    importScripts(runtime + 'pyodide.js');
    const py = await loadPyodide({indexURL: runtime});
    await py.loadPackage(['numpy','pillow']);
    const files = ['convert.py','link.py','poses.py','text.dat',edition+'/layout.json',edition+'/engine.dat',edition+'/generate.py'];
    await Promise.all(files.map(async path => {
      const response = await fetch(path + "?v=031");
      if (!response.ok) throw Error('Could not load ' + path);
      py.FS.writeFile(path.split('/').pop().replace('engine.dat','engine.bin'), new Uint8Array(await response.arrayBuffer()));
    }));
    postMessage({status: 'Converting E1M1, graphics and music on this device…'});
    py.FS.writeFile('input.wad', new Uint8Array(wad));
    py.runPython("import convert, generate, link\nopen('result.prg','wb').write(link.link())");
    const bytes = py.FS.readFile('result.prg');
    postMessage({bytes}, [bytes.buffer]);
  } catch (error) {
    postMessage({error: error.message});
  }
};
