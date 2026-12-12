// Mesure d'audience avec GoatCounter auto-hébergé sur le Pi : sans cookie,
// sans données personnelles, donc pas de bandeau de consentement nécessaire.
(() => {
  const s = document.createElement('script');
  s.async = true;
  s.src = '/count.js';
  s.dataset.goatcounter = 'https://alexandrerodenas.fr/count';
  document.head.appendChild(s);

  // Clic sur un .apk → événement « apk/<fichier> » ; clic vers un autre site → « out/<hôte><chemin> »
  document.addEventListener('click', (e) => {
    const link = e.target.closest('a[href]');
    if (!link || !window.goatcounter?.count) return;
    const url = new URL(link.href, location.href);
    if (url.pathname.endsWith('.apk')) {
      const file = url.pathname.split('/').pop();
      window.goatcounter.count({ path: `apk/${file}`, title: `Téléchargement ${file}`, event: true });
    } else if (url.protocol.startsWith('http') && url.hostname !== location.hostname) {
      window.goatcounter.count({ path: `out/${url.hostname}${url.pathname}`, title: `Sortie ${url.hostname}`, event: true });
    }
  });
})();
