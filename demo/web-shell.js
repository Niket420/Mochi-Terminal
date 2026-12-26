// A practice shell for the website. It stands in for the real one, so the app's page runs unchanged.
(() => {
  let out = () => {}, cols = 80, line = '', pos = 0, row = 0, at = 0;
  const history = [];
  const prompt = '\x1b[35m❯\x1b[0m ';
  const say = text => out(text.replace(/\n/g, '\r\n'));
  const newPrompt = () => { line = ''; pos = row = 0; say(prompt); };

  function redraw() {
    say((row ? `\x1b[${row}A` : '') + '\r\x1b[J' + prompt + line);
    const end = 2 + line.length, cur = 2 + pos;
    if (end % cols === 0) say('\n');
    const up = Math.floor(end / cols) - Math.floor(cur / cols);
    say((up ? `\x1b[${up}A` : '') + '\r' + (cur % cols ? `\x1b[${cur % cols}C` : ''));
    row = Math.floor(cur / cols);
  }

  // change a setting by name, ignoring case
  function choose(key, names, wanted, label) {
    const found = names.find(n => n.toLowerCase() === wanted.toLowerCase())
      ?? (wanted && names.find(n => n.toLowerCase().startsWith(wanted.toLowerCase())));
    if (!found) throw new Error(`${label}: pick one of ${names.join(', ')}`);
    state[key] = found;
    apply();
    if (key === 'sound') play('enter');
    return `${label} set to ${found}`;
  }

  const files = { 'notes.txt':'Mochi was here. Try: theme sakura', 'todo.txt':'1. install mochi\n2. show a friend' };
  const commands = {
    help: () => ['theme <name>       change colours', 'background <name>  change the scene', 'buddy <name>       change your companion',
                 'sound <name>       change the typing sound', 'volume <0-100>', 'settings           open the settings panel',
                 'ls, cat, echo, date, pwd, whoami, clear'].join('\n'),
    theme:      arg => choose('theme', Object.keys(themes), arg, 'theme'),
    background: arg => choose('scene', Object.keys(scenes), arg, 'background'),
    buddy:      arg => choose('buddy', [...$('buddy').options].map(o => o.value), arg, 'buddy'),
    sound:      arg => choose('sound', Object.keys(sounds), arg, 'sound'),
    volume: arg => {
      const n = Number(arg);
      if (!arg || !(n >= 0 && n <= 100)) throw new Error('volume: give a number from 0 to 100');
      state.volume = n; apply(); return `volume set to ${n}`;
    },
    settings: () => { setTimeout(() => showPanel(true)); },
    ls:     () => Object.keys(files).join('   '),
    cat:    arg => { if (!Object.hasOwn(files, arg)) throw new Error(`cat: ${arg}: no such file`); return files[arg]; },
    echo:   arg => arg,
    date:   () => new Date().toString(),
    pwd:    () => '/home/visitor',
    whoami: () => 'visitor',
    clear:  () => { out('\x1b[2J\x1b[3J\x1b[H'); },
  };

  function enter() {
    pos = line.length; redraw(); say('\n');
    const [name, ...args] = line.trim().split(/\s+/);
    if (name) {
      history.push(line);
      let code = 0;
      try {
        if (!Object.hasOwn(commands, name)) throw new Error(`command not found: ${name} (this is a demo, try help)`);
        const result = commands[name](args.join(' '));
        if (result) say(result + '\n');
      } catch (e) { code = 1; say(`\x1b[31m${e.message}\x1b[0m\n`); }
      say(`\x1b]133;D;${code}\x07`);             // the same signal the real shell sends
    }
    at = history.length;
    newPrompt();
  }

  function input(data) {
    for (const key of data.match(/\x1b\[[0-9;]*[A-Za-z~]|[\s\S]/gu) ?? []) {
      if (key === '\r') { enter(); continue; }
      if (key === '\x03') { pos = line.length; redraw(); say('^C\n'); newPrompt(); continue; }
      if (key === '\x0c') { out('\x1b[2J\x1b[H'); row = 0; }
      else if (key === '\x7f') { if (pos) { line = line.slice(0, pos - 1) + line.slice(pos); pos--; } }
      else if (key === '\x1b[D') pos = Math.max(0, pos - 1);
      else if (key === '\x1b[C') pos = Math.min(line.length, pos + 1);
      else if (key === '\x1b[A' || key === '\x1b[B') {
        at = Math.max(0, Math.min(history.length, at + (key === '\x1b[A' ? -1 : 1)));
        line = history[at] ?? ''; pos = line.length;
      }
      else if (/^[ -~]$/.test(key) && line.length < 300) { line = line.slice(0, pos) + key + line.slice(pos); pos++; }
      else continue;
      redraw();
    }
  }

  const script = ['ls', 'theme sakura', 'buddy hana', 'background sunset', 'echo "hello there"', 'oops', 'buddy shinobi', 'theme ocean', 'background starry', 'clear'];
  let timer, step = 0, char = 0, touched = false;
  function autoplay() {
    const command = script[step % script.length];
    if (char < command.length) { input(command[char++]); mood('typing', 300); timer = setTimeout(autoplay, 70 + Math.random() * 60); }
    else { input('\r'); char = 0; step++; timer = setTimeout(autoplay, 1800); }
  }
  const pause = () => { clearTimeout(timer); timer = null; };
  function takeOver() {
    if (touched) return;
    touched = true; pause(); char = 0; line = ''; pos = 0; redraw();
  }
  addEventListener('pointerdown', takeOver, true);
  addEventListener('keydown', takeOver, true);

  // lets the website's sound list play a pack: a short burst of typing, then Enter
  let preview = [];
  window.hear = name => {
    takeOver();
    preview.forEach(clearTimeout);
    state.sound = name;
    apply();
    play('key');                                   // first one right away, while the click still counts
    preview = [120, 230, 370, 470, 600, 720].map(ms => setTimeout(play, ms, 'key'));
    preview.push(setTimeout(play, 980, 'enter'));
  };

  // the website's command buttons: type the command out, with the typing sound
  let typing = [];
  window.typeOut = command => {
    takeOver();
    typing.forEach(clearTimeout);
    term.focus();
    line = ''; pos = 0; redraw();
    const press = key => {
      play(key === '\r' ? 'enter' : 'key');
      input(key);
      mood(key === '\r' ? document.getElementById('pet').dataset.mood : 'typing', 500);
    };
    const [first, ...rest] = [...command, '\r'];
    press(first);                                  // right away, while the click still allows sound
    typing = rest.map((key, i) => setTimeout(press, (i + 1) * 85, key));
  };

  new MutationObserver(() => parent.postMessage({ theme:state.theme }, '*'))
    .observe(document.documentElement, { attributes:true, attributeFilter:['style'] });

  window.shell = {
    start(c) { cols = c; say('This is a practice shell in your browser. Type \x1b[1mhelp\x1b[0m and press Return.\n'); newPrompt(); },
    write: input,
    resize(c) { cols = c; },
    onData(fn) { out = fn; },
  };

  // the buttons on the website type commands for the visitor
  addEventListener('message', e => {
    if (e.source !== parent) return;
    if (e.data?.hear) return window.hear(e.data.hear);
    if (e.data?.auto === false) return pause();
    if (e.data?.auto) { if (!touched && !timer) timer = setTimeout(autoplay, 900); return; }
    if (typeof e.data?.run !== 'string') return;
    window.typeOut(e.data.run.slice(0, 100));
  });
})();
