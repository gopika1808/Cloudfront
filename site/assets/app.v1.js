async function measure() {
  const set = (id, value) => { document.getElementById(id).textContent = value; };
  const start = performance.now();
  try {
    const res = await fetch('/', { method: 'HEAD', cache: 'no-store' });
    set('rtt', Math.round(performance.now() - start) + ' ms');
    set('pop', res.headers.get('x-amz-cf-pop') || 'not served by CloudFront');
    set('cache', res.headers.get('x-cache') || 'n/a');
    set('age', res.headers.get('age') || '0');
  } catch (err) {
    ['pop', 'cache', 'age', 'rtt'].forEach((id) => set(id, 'request failed'));
  }
}
document.getElementById('again').addEventListener('click', measure);
measure();
