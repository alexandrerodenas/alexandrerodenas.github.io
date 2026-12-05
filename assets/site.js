// Bascule FR / EN, mémorisée entre les pages
function switchLang(lang) {
  document.querySelectorAll('.lang-fr').forEach(el => el.classList.toggle('hidden', lang !== 'fr'));
  document.querySelectorAll('.lang-en').forEach(el => el.classList.toggle('hidden', lang !== 'en'));
  document.getElementById('btn-fr')?.classList.toggle('active', lang === 'fr');
  document.getElementById('btn-en')?.classList.toggle('active', lang === 'en');
  document.documentElement.lang = lang;
  try { localStorage.setItem('lang', lang); } catch {}
}

// Versions PyPI des serveurs MCP, récupérées en direct
async function loadPypiVersion(el) {
  try {
    const r = await fetch(`https://pypi.org/pypi/${el.dataset.pypi}/json`);
    if (!r.ok) throw new Error(r.status);
    const data = await r.json();
    el.innerHTML = `<span class="status fade-in"><span class="dot"></span>v${data.info.version}</span>`;
  } catch {
    el.innerHTML = `<span class="status"><span class="dot off"></span>—</span>`;
  }
}

document.addEventListener('DOMContentLoaded', () => {
  let saved = null;
  try { saved = localStorage.getItem('lang'); } catch {}
  if (saved === 'en') switchLang('en');
  document.querySelectorAll('[data-pypi]').forEach(loadPypiVersion);
});
