#!/usr/bin/env node
/**
 * Fetch Rotor's store signing material from Expo (EAS credentials, created for 1.0) so the
 * Godot builds sign with the same identity: the same Android upload key Play already knows,
 * and the App Store distribution certificate + profile for com.behtoyi.rotor.
 *   node scripts/ci/eas_credentials.mjs ios|android
 * Needs EXPO_TOKEN. Writes files into $RUNNER_TEMP/rotor-signing (mode 600) and paths and
 * passwords into $GITHUB_ENV, masked. Prints only non-secret facts (types, expiry, serials).
 */
import { mkdirSync, writeFileSync, appendFileSync, chmodSync } from 'node:fs';
import { join } from 'node:path';

const PROJECT = 'a88fa564-ba65-4d4d-ab71-fcf1cbfb3784';
const BUNDLE = 'com.behtoyi.rotor';
const platform = process.argv[2];
const token = process.env.EXPO_TOKEN;
if (!token) throw new Error('EXPO_TOKEN is not set');
const dir = join(process.env.RUNNER_TEMP || '/tmp', 'rotor-signing');
mkdirSync(dir, { recursive: true, mode: 0o700 });

async function gql(query, variables = {}) {
  const res = await fetch('https://api.expo.dev/graphql', {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ query, variables }),
  });
  const json = await res.json();
  if (json.errors?.length) throw new Error('EAS GraphQL: ' + json.errors.map((e) => e.message).join('; '));
  return json.data;
}

function secret(name, value) {
  console.log(`::add-mask::${value}`);
  if (process.env.GITHUB_ENV) appendFileSync(process.env.GITHUB_ENV, `${name}=${value}\n`);
}
function env(name, value) {
  if (process.env.GITHUB_ENV) appendFileSync(process.env.GITHUB_ENV, `${name}=${value}\n`);
}
function file(name, b64) {
  const p = join(dir, name);
  writeFileSync(p, Buffer.from(b64, 'base64'));
  chmodSync(p, 0o600);
  return p;
}

if (platform === 'ios') {
  const data = await gql(
    `query($id: String!) { app { byId(appId: $id) { iosAppCredentials {
      appleAppIdentifier { bundleIdentifier }
      iosAppBuildCredentialsList { iosDistributionType
        distributionCertificate { certificateP12 certificatePassword serialNumber validityNotAfter }
        provisioningProfile { provisioningProfile developerPortalIdentifier expiration } } } } } }`,
    { id: PROJECT },
  );
  const creds = data.app.byId.iosAppCredentials.find((c) => c.appleAppIdentifier?.bundleIdentifier === BUNDLE);
  const build = creds?.iosAppBuildCredentialsList?.find((b) => b.iosDistributionType === 'APP_STORE');
  if (!build?.distributionCertificate?.certificateP12 || !build?.provisioningProfile?.provisioningProfile) {
    throw new Error(`No App Store credentials for ${BUNDLE} on EAS`);
  }
  const cert = build.distributionCertificate;
  const prof = build.provisioningProfile;
  console.log(`iOS: certificate ${cert.serialNumber} valid until ${cert.validityNotAfter}; profile ${prof.developerPortalIdentifier} expires ${prof.expiration}`);
  env('IOS_CERT_PATH', file('dist.p12', cert.certificateP12));
  secret('IOS_CERT_PASSWORD', cert.certificatePassword);
  env('IOS_PROFILE_PATH', file('appstore.mobileprovision', prof.provisioningProfile));
} else if (platform === 'android') {
  const data = await gql(
    `query($id: String!, $pkg: String!) { app { byId(appId: $id) {
      androidAppCredentials(filter: { applicationIdentifier: $pkg }) {
        androidAppBuildCredentialsList { isDefault name
          androidKeystore { keystore keystorePassword keyAlias keyPassword type } } } } } }`,
    { id: PROJECT, pkg: BUNDLE },
  );
  const list = data.app.byId.androidAppCredentials.flatMap((c) => c.androidAppBuildCredentialsList);
  const build = list.find((b) => b.isDefault) ?? list[0];
  const ks = build?.androidKeystore;
  if (!ks?.keystore) throw new Error(`No Android keystore for ${BUNDLE} on EAS`);
  console.log(`Android: keystore "${build.name}" (${ks.type}), alias length ${ks.keyAlias.length}`);
  env('ANDROID_KEYSTORE_PATH', file('upload.jks', ks.keystore));
  secret('ANDROID_KEYSTORE_PASSWORD', ks.keystorePassword);
  secret('ANDROID_KEY_ALIAS', ks.keyAlias);
  secret('ANDROID_KEY_PASSWORD', ks.keyPassword || ks.keystorePassword);
} else {
  throw new Error('usage: eas_credentials.mjs ios|android');
}
