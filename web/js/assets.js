// The single-file build carries local images and samples in a JSON script.
// Allocate each blob only once, when the user first visits its screen or song.
const bundle = globalThis.document?.getElementById?.('orchestra-assets');
const embedded = bundle ? JSON.parse(bundle.textContent) : null;
bundle?.remove();

export function assetURL(path) {
  if (!embedded || !Object.hasOwn(embedded, path)) return path;
  const item = embedded[path];
  if (typeof item === 'string') return item;
  const [type, payload] = item;
  const decoded = atob(payload);
  const bytes = new Uint8Array(decoded.length);
  for (let i = 0; i < bytes.length; i++) bytes[i] = decoded.charCodeAt(i);
  const url = URL.createObjectURL(new Blob([bytes], { type }));
  embedded[path] = url;
  return url;
}

export function podiumURL(id) {
  const file = !id || id === 'podium_star' ? 'podium' : id;
  return assetURL('assets/art/' + file + '.webp');
}

export function backURL(id) {
  return !id || id === 'back_none' ? null : assetURL('assets/back/' + id + '.png');
}
