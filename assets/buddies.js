const buddies = (() => { const faces = `
  <g class="face idle"><g class="eyes"><circle cx="11" cy="19" r="2.6" fill="#2b1b3d"/><circle cx="21" cy="19" r="2.6" fill="#2b1b3d"/></g><path d="M14 24q2 2 4 0" fill="none" stroke="#2b1b3d"/></g>
  <g class="face typing" stroke="#2b1b3d" stroke-width="1.6" fill="none"><path d="M8 17l5 2-5 2M24 17l-5 2 5 2"/><circle cx="16" cy="25" r="1.5"/></g>
  <g class="face happy" stroke="#2b1b3d" stroke-width="1.8" fill="none"><path d="M8 20q3-5 6 0M18 20q3-5 6 0M13 23q3 5 6 0"/></g>
  <g class="face sad"><g stroke="#2b1b3d" stroke-width="1.6" fill="none"><path d="M8 19h6M18 19h6M13 26q3-3 6 0"/></g><path d="M10 20v7M22 20v7" stroke="#5ab8ff" stroke-width="2.5"/></g>
  <g class="face sleep" stroke="#2b1b3d" stroke-width="1.6" fill="none"><path d="M8 19q3 3 6 0M18 19q3 3 6 0"/><text x="27" y="6" fill="#fff" stroke="none" font-size="10">z</text></g>`;
const chibi = (back, head, front) => `<svg viewBox="0 0 32 34">${back}<ellipse cx="16" cy="19" rx="14" ry="13" fill="${head}"/>${front}<circle cx="7" cy="23" r="2" fill="#ff7aa8" opacity=".6"/><circle cx="25" cy="23" r="2" fill="#ff7aa8" opacity=".6"/>${faces}</svg>`;

const buddies = {
  'Neko':  chibi('<path d="M3 15L4 1L14 8ZM29 15L28 1L18 8Z" fill="#ffd9a8"/>', '#ffe8c9', ''),
  'Hana':  chibi('<circle cx="3" cy="14" r="6" fill="#ff77b7"/><circle cx="29" cy="14" r="6" fill="#ff77b7"/>', '#ffe0cc', '<path d="M2 18Q2 4 16 4T30 18Q24 10 20 14Q18 9 12 15Q9 11 2 18Z" fill="#ff77b7"/>'),
  'Shinobi': chibi('<path d="M2 16L1 4L9 8L11 0L17 6L25 1L25 9L32 8L29 17Z" fill="#6b4fa0"/><path d="M28 14l6-2-3 5 3 4-7-2Z" fill="#d94a4a"/>', '#ffdfc4', '<path d="M2 15Q3 7 16 6T30 15Q16 10 2 15Z" fill="#d94a4a"/><rect x="11" y="7.5" width="10" height="5" rx="1" fill="#cfd6e4"/><path d="M16 8l1 2-1 2-1-2Z" fill="#55607a"/>'),
  'Kumo':  chibi('<path d="M10 9Q14-2 24 3Q17 3 18 9Z" fill="#cfe6ff"/>', '#e8f4ff', ''),
  'Bolt':   chibi('<path d="M16 8V2" stroke="#7d8aa3" stroke-width="2"/><circle cx="16" cy="2" r="2.5" fill="#ffc845"/><rect x="0" y="15" width="4" height="9" rx="2" fill="#7d8aa3"/><rect x="28" y="15" width="4" height="9" rx="2" fill="#7d8aa3"/><rect x="2" y="7" width="28" height="25" rx="7" fill="#9fb0cc"/>', 'none', '<rect x="5" y="12" width="22" height="17" rx="5" fill="#dff6ff"/>'),
  'Sprout': chibi('<path d="M16 9V3" stroke="#3f8f46" stroke-width="2"/><path d="M16 4Q8-3 5 4Q11 9 16 4ZM16 4Q23-4 28 3Q22 9 16 4Z" fill="#5fbf63"/>', '#c9efb0', ''),
  'Astro':  chibi('<circle cx="16" cy="18" r="16" fill="#f4f6fb"/><rect x="0" y="14" width="4" height="9" rx="2" fill="#ff8a4c"/><rect x="28" y="14" width="4" height="9" rx="2" fill="#ff8a4c"/>', '#2f3a63', '<ellipse cx="16" cy="20" rx="11.5" ry="10.5" fill="#ffe0c7"/><path d="M6 12Q10 7 17 7" fill="none" stroke="#9fb4ff" stroke-width="2" stroke-linecap="round"/>'),
  'Hoot':   chibi('<path d="M3 13L2 1L13 7ZM29 13L30 1L19 7Z" fill="#8a5a3b"/>', '#a9714b', '<circle cx="11" cy="19" r="6" fill="#fff3df"/><circle cx="21" cy="19" r="6" fill="#fff3df"/><path d="M14 14h4l-2 3.5Z" fill="#f2a33a"/>'),
  'Inku':   chibi('<g fill="#b69cff"><circle cx="5" cy="29" r="4"/><circle cx="12" cy="31" r="4"/><circle cx="20" cy="31" r="4"/><circle cx="27" cy="29" r="4"/></g>', '#b69cff', '<circle cx="8" cy="11" r="2" fill="#d9caff"/><circle cx="13" cy="8.500" r="1.200" fill="#d9caff"/>'),
  'Toast':  chibi('<path d="M3 12Q0 3 10 4Q16 1 22 4Q32 3 29 12V30Q29 33 26 33H6Q3 33 3 30Z" fill="#c98a45"/>', 'none', '<path d="M6 12Q4 7 11 7Q16 5 21 7Q28 7 26 12V29Q26 30 25 30H7Q6 30 6 29Z" fill="#ffe3a8"/><rect x="18" y="8" width="6" height="4" rx="1" fill="#fff6b8" transform="rotate(12 21 10)"/>'),
};

; return buddies; })();
