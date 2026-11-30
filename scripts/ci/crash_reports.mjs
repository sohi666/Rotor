// Recent TestFlight crash reports (testers who tapped "Share" after a crash), via the App Store
// Connect API. Prints only the crash type and the crashed thread's stack: the repo is public, so
// no tester email, comment or device identifiers are printed.
// env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8; BUNDLE_ID (default com.behtoyi.rotor), LIMIT
import crypto from 'node:crypto';

const { ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 } = process.env;
const BUNDLE = process.env.BUNDLE_ID || 'com.behtoyi.rotor';
const LIMIT = Number(process.env.LIMIT || 5);

function jwt() {
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const head = b64({ alg: 'ES256', kid: ASC_KEY_ID, typ: 'JWT' });
  const body = b64({ iss: ASC_ISSUER_ID, iat: now, exp: now + 900, aud: 'appstoreconnect-v1' });
  const sig = crypto.sign('sha256', Buffer.from(`${head}.${body}`), { key: ASC_KEY_P8, dsaEncoding: 'ieee-p1363' });
  return `${head}.${body}.${sig.toString('base64url')}`;
}

async function get(path) {
  const r = await fetch(`https://api.appstoreconnect.apple.com${path}`, { headers: { Authorization: `Bearer ${jwt()}` } });
  if (!r.ok) throw new Error(`${path}: HTTP ${r.status} ${(await r.text()).slice(0, 300)}`);
  return r.json();
}

const scrub = (s) => s.replace(/[\w.+-]+@[\w-]+\.[\w.]+/g, '<email>').replace(/[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}/gi, '<uuid>');

const apps = await get(`/v1/apps?filter[bundleId]=${BUNDLE}&fields[apps]=bundleId`);
const app = apps.data[0];
if (!app) throw new Error('app not found');
const subs = await get(`/v1/apps/${app.id}/betaFeedbackCrashSubmissions?limit=${LIMIT}&sort=-createdDate&include=build&fields[builds]=version`);
const builds = Object.fromEntries((subs.included || []).map((b) => [b.id, b.attributes.version]));
console.log(`${subs.data.length} crash report(s)`);
for (const s of subs.data) {
  const a = s.attributes;
  const build = builds[s.relationships?.build?.data?.id] ?? '?';
  console.log(`\n===== ${a.createdDate} build ${build} ${a.deviceModel ?? ''} iOS ${a.osVersion ?? ''} ${a.appUptimeInMilliseconds ? `uptime ${Math.round(a.appUptimeInMilliseconds / 1000)} s` : ''}`);
  try {
    const log = await get(`/v1/betaFeedbackCrashSubmissions/${s.id}/crashLog`);
    const text = log.data?.attributes?.logText || '';
    const lines = text.split('\n');
    const keep = [];
    let crashed = -1;
    for (let i = 0; i < lines.length; i++) {
      const l = lines[i];
      if (/^(Exception Type|Exception Codes|Exception Subtype|Exception Reason|Termination Reason|Termination Description|Triggered by Thread|Crashed Thread|Application Specific Information)/.test(l)) keep.push(l);
      if (/^Thread \d+ (name|Crashed)/.test(l) && /Crashed/.test(l)) crashed = i;
      if (/"exception"|"termination"|"faultingThread"|"asi"/.test(l)) keep.push(l.slice(0, 400));
    }
    console.log(scrub(keep.join('\n')));
    if (crashed >= 0) {
      const out = [];
      for (let i = crashed; i < lines.length && i < crashed + 45 && !(i > crashed && lines[i].trim() === ''); i++) out.push(lines[i]);
      console.log(scrub(out.join('\n')));
    } else if (text.trim().startsWith('{') || text.includes('"threads"')) {
      // .ips JSON: print the faulting thread's frames with their image names
      try {
        const j = JSON.parse(text.slice(text.indexOf('\n') + 1));
        const imgs = j.usedImages || [];
        const t = j.threads?.[j.faultingThread ?? 0];
        console.log('faulting thread', j.faultingThread, t?.name || '');
        for (const f of (t?.frames || []).slice(0, 45)) console.log(`  ${imgs[f.imageIndex]?.name ?? '?'} ${f.symbol ?? ''}+${f.symbolLocation ?? f.imageOffset}`);
      } catch (e) {
        console.log('could not parse JSON crash log:', e.message);
      }
    }
  } catch (e) {
    console.log('crash log not available:', e.message);
  }
}
