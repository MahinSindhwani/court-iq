{{flutter_js}}
{{flutter_build_config}}

// Loads Firebase while the app is still downloading. The version has to match
// the firebase_core package; test/web_test.dart checks it.
const firebaseVersion = '13.3.0';
const loadFirebase = async () => {
  const load = (name) =>
    import(`https://www.gstatic.com/firebasejs/${firebaseVersion}/firebase-${name}.js`);
  // Safari needs the core to finish before the others start.
  const core = await load('app');
  const [auth, firestore] = await Promise.all([
    load('auth'),
    load('firestore-pipelines'),
  ]);
  // On phones and in Safari, Firebase opens Google's popup sign-in page before
  // it says who is signed in. Only email sign-in is used, so wait until asked.
  class PopupResolver extends auth.browserPopupRedirectResolver {
    get _shouldInitProactively() {
      return false;
    }
  }
  window.firebase_auth = { ...auth, browserPopupRedirectResolver: PopupResolver };
  window.firebase_firestore = firestore;
  // Last, as the app takes this to mean that all three are ready.
  window.firebase_core = core;
};
// If this fails, the app loads Firebase itself.
const firebaseReady = loadFirebase().catch(() => {});

// Keeps the app's files on the device, for the next time it opens.
const keepFiles = async () => {
  if (!navigator.serviceWorker) return;
  const used = performance.getEntriesByType('resource').map((entry) => entry.name);
  const wasm = used.some((url) => url.endsWith('/main.dart.wasm'));
  await navigator.serviceWorker.register(wasm ? 'sw.js?wasm' : 'sw.js?js');

  // Flutter's engine and Firebase. Ones from older versions are dropped.
  const libraries = new Set(
    used.filter((url) => url.startsWith('https://www.gstatic.com/')),
  );
  const cache = await caches.open('libraries');
  const kept = (await cache.keys()).map((request) => request.url);
  await Promise.all([
    ...[...libraries].filter((url) => !kept.includes(url)).map((url) => cache.add(url)),
    ...kept.filter((url) => !libraries.has(url)).map((url) => cache.delete(url)),
  ]);
};
window.addEventListener(
  'flutter-first-frame',
  // Without the kept files the app still works, from the network.
  () => setTimeout(() => keepFiles().catch(() => {}), 1000),
  { once: true },
);

// Flutter leaves its faster engine off in Safari. Versions before 26.2 can't
// run it and still get the other one.
const config = { wasmAllowList: { webkit: true }, suppressMultithreadingWarning: true };
_flutter.loader.load({
  config,
  onEntrypointLoaded: async (engine) => {
    const app = await engine.initializeEngine(config);
    await firebaseReady;
    await app.runApp();
  },
});
