{{flutter_js}}
{{flutter_build_config}}

window.addEventListener('flutter-first-frame', () => {
  document.getElementById('launch')?.remove();
}, { once: true });

const base = new URL(document.baseURI);
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.register(new URL('sw.js', base), {
    scope: base.pathname,
    updateViaCache: 'none',
  }).catch((error) => console.warn('Plate Notes offline setup did not finish.', error));
}

_flutter.loader.load({
  config: {
    canvasKitBaseUrl: new URL('canvaskit/', base).href,
    fontFallbackBaseUrl: new URL('fallback-fonts/', base).href,
  },
}).catch((error) => {
  const status = document.getElementById('launch-status');
  if (status) status.textContent = 'Plate Notes couldn’t load. Check your connection and reload.';
  console.error(error);
});
