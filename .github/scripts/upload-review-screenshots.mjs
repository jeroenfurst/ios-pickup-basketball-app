import { sign } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { setTimeout as delay } from 'node:timers/promises';

const app = '6846768469';
const expectedBuild = 'a1fe3ca4-1fd0-4351-8267-a10bae7be076';
const screenshotFiles = [
  ['01-Spelers', 'C119525A-C243-4420-9EE2-9384B38DD40B'],
  ['02-Indelen', 'D6FCC5AE-FCF2-4067-8B71-964D2C9DFC73'],
  ['03-Teams', '4BF397E8-5382-4B58-BA8D-958EA1654159'],
];
const placementType = 'APP_SCREENSHOT';

const now = Math.floor(Date.now() / 1000);
const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const header = encode({ alg: 'ES256', kid: process.env.ASC_KEY_ID, typ: 'JWT' });
const claims = encode({ iss: process.env.ASC_ISSUER, iat: now, exp: now + 600, aud: 'appstoreconnect-v1' });
const signedContent = header + '.' + claims;
const signature = sign('sha256', Buffer.from(signedContent), {
  key: process.env.ASC_PRIVATE_KEY,
  dsaEncoding: 'ieee-p1363',
}).toString('base64url');

async function api(path, method = 'GET', data) {
  const response = await fetch('https://api.appstoreconnect.apple.com/v1/' + path, {
    method,
    headers: {
      Authorization: 'Bearer ' + signedContent + '.' + signature,
      'Content-Type': 'application/json',
    },
    body: data && JSON.stringify({ data }),
    redirect: 'error',
    signal: AbortSignal.timeout(30000),
  });
  const result = await response.json();
  if (!response.ok) {
    const errors = result.errors?.map(({ code, title, source }) => ({ code, title, source }));
    throw new Error(method + ' ' + path + ' returned ' + response.status + ' ' + JSON.stringify(errors));
  }
  return result.data;
}

const versions = await api('apps/' + app + '/appStoreVersions?filter[platform]=IOS&filter[versionString]=1.0');
const version = versions.find(({ attributes }) => (attributes.appVersionState ?? attributes.appStoreState) === 'PREPARE_FOR_SUBMISSION');
if (!version) throw new Error('Court Split iOS 1.0 is not preparing for submission.');
const build = await api('appStoreVersions/' + version.id + '/build');
if (build?.id !== expectedBuild || build.attributes.version !== '3') throw new Error('Unexpected attached build.');

const [localizations, library, catalog] = await Promise.all([
  api('appStoreVersions/' + version.id + '/appStoreVersionLocalizations'),
  api('apps/' + app + '/assetLibrary'),
  api('appAssetLibraryRefData?filter[placementTypes]=APP_SCREENSHOT'),
]);
const dutch = localizations.find(({ attributes }) => attributes.locale === 'nl-NL');
if (!dutch) throw new Error('Dutch localization is missing.');
const groups = catalog.flatMap(({ attributes }) => attributes.placementProfileGroups ?? []);
const group = groups.find(({ placementProfileGroupId }) => /IPHONE.*DYNAMIC_ISLAND.*MEDIUM/.test(placementProfileGroupId));
if (!group) throw new Error('The required iPhone display group is missing.');
const placementGroup = group.placementProfileGroupId;
console.log('Verified build 3, Dutch localization and ' + placementGroup);

const libraryPath = 'appAssetLibraries/' + library.id + '/images?limit=100';
const placementPath = 'appStoreVersionLocalizations/' + dutch.id + '/placements?filter[placementType]='
  + placementType + '&filter[placementGroup]=' + placementGroup + '&include=image';
const [existingImages, existingPlacements] = await Promise.all([api(libraryPath), api(placementPath)]);
const placementIds = [];
for (const [name, artifactName] of screenshotFiles) {
  const fileName = 'Court-Split-3-' + name + '.png';
  const content = await readFile('review-screenshots/' + artifactName + '.png');
  if (content.readUInt32BE(16) !== 1206 || content.readUInt32BE(20) !== 2622 || content[25] !== 2) {
    throw new Error('Unexpected PNG format for ' + fileName);
  }
  const imageType = 'appAssetLibraryImages';
  let image = existingImages.find(({ attributes }) => attributes.fileName === fileName
    && ['UPLOAD_COMPLETE', 'PREPARE_FOR_SUBMISSION'].includes(attributes.state));
  if (!image) {
    image = await api(imageType, 'POST', {
      type: imageType,
      attributes: { fileName, fileSize: content.length, category: 'APP_SCREENSHOTS_AND_PREVIEWS', referenceName: name },
      relationships: { assetLibrary: { data: { type: 'appAssetLibraries', id: library.id } } },
    });
    for (const operation of image.attributes.uploadOperations) {
      const transfer = await fetch(operation.url, {
        method: operation.method,
        headers: Object.fromEntries(operation.requestHeaders.map(({ name, value }) => [name, value])),
        body: content.subarray(operation.offset, operation.offset + operation.length),
        redirect: 'error',
        signal: AbortSignal.timeout(30000),
      });
      if (!transfer.ok) throw new Error('Screenshot transfer returned ' + transfer.status);
    }
    await api(imageType + '/' + image.id, 'PATCH', {
      id: image.id,
      type: imageType,
      attributes: { uploaded: true },
    });
  }
  let placement = existingPlacements.find((entry) => entry.relationships?.image?.data?.id === image.id);
  if (!placement) {
    placement = await api('appAssetLibraryPlacements', 'POST', {
      type: 'appAssetLibraryPlacements',
      attributes: { placementType, placementGroup },
      relationships: {
        image: { data: { type: imageType, id: image.id } },
        appStoreVersionLocalization: { data: { type: dutch.type, id: dutch.id } },
      },
    });
  }
  placementIds.push(placement.id);
  console.log('Placed ' + fileName + ' (' + placement.attributes.state + ')');
}

for (let attempt = 0; attempt < 18; attempt++) {
  const placements = await api(placementPath);
  const added = placements.filter(({ id }) => placementIds.includes(id));
  if (added.length === screenshotFiles.length
    && added.every(({ attributes }) => attributes.state === 'PARENT_PREPARE_FOR_SUBMISSION')) {
    console.log('Verified all three Dutch iPhone screenshots are prepared for submission.');
    process.exit(0);
  }
  if (attempt === 17) {
    throw new Error('Screenshot processing not confirmed. States: ' + added.map(({ attributes }) => attributes.state).join(', '));
  }
  await delay(5000);
}
