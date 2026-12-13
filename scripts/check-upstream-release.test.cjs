const assert = require('node:assert/strict');
const { test } = require('node:test');
const check = require('./check-upstream-release.cjs');
const { selectVersion } = check;

const release = (tag_name, extra = {}) => ({ tag_name, draft: false, prerelease: false, ...extra });

for (const [name, upstream, local, expected] of [
  ['first release', release('2.50.0'), [], '2.50.0'],
  ['new upstream version', release('2.50.0'), [release('2.44.0')], '2.50.0'],
  ['numeric comparison', release('2.10.0'), [release('2.9.9')], '2.10.0'],
  ['optional upstream v prefix', release('v2.50.0'), [], '2.50.0'],
  ['already published', release('2.50.0'), [release('2.50.0')], ''],
  ['local v prefix', release('2.50.0'), [release('v2.50.0')], ''],
  ['never downgrade', release('2.44.0'), [release('2.50.0')], ''],
  ['unordered local releases', release('2.50.0'), [release('2.44.0'), release('3.0.0')], ''],
  ['ignore upstream prereleases', release('2.50.0', { prerelease: true }), [], ''],
  ['ignore upstream drafts', release('2.50.0', { draft: true }), [], ''],
  ['reject nonstandard version tags', release('nightly'), [], ''],
  ['reject prerelease suffixes', release('2.50.0-rc1'), [], ''],
  ['reject leading zeroes', release('02.50.0'), [], ''],
  ['reject shell characters', release('2.50.0; echo invalid'), [], ''],
  ['drafts do not count as published', release('2.50.0'), [release('2.50.0', { draft: true })], '2.50.0'],
  ['promote a local preview', release('2.50.0'), [release('2.50.0', { prerelease: true })], '2.50.0'],
  ['ignore unrelated local tags', release('2.50.0'), [release('apt-snapshot')], '2.50.0'],
]) {
  test(name, () => assert.equal(selectVersion(upstream, local), expected));
}

function fixture({ error, local = [] } = {}) {
  const outputs = {};
  const context = { repo: { owner: 'example', repo: 'packages' } };
  const listReleases = () => {};
  const github = {
    rest: { repos: {
      getLatestRelease: async args => {
        assert.deepEqual(args, { owner: 'ecmwf', repo: 'eccodes' });
        if (error) throw error;
        return { data: release('2.50.0') };
      },
      listReleases,
    } },
    paginate: async (method, args) => {
      assert.equal(method, listReleases);
      assert.deepEqual(args, { ...context.repo, per_page: 100 });
      return local;
    },
  };
  const core = { info() {}, setOutput(name, value) { outputs[name] = value; } };
  return { github, context, core, outputs };
}

test('API check publishes a version output', async () => {
  const args = fixture();
  await check(args);
  assert.deepEqual(args.outputs, { version: '2.50.0' });
});

test('uses all pages of local releases when deciding to skip', async () => {
  const args = fixture({ local: [release('2.44.0'), release('2.50.0')] });
  await check(args);
  assert.deepEqual(args.outputs, { version: '' });
});

test('no upstream release is a successful no-op', async () => {
  const args = fixture({ error: { status: 404 } });
  await check(args);
  assert.deepEqual(args.outputs, { version: '' });
});

test('API errors fail the check instead of appearing up to date', async () => {
  const error = Object.assign(new Error('API unavailable'), { status: 503 });
  await assert.rejects(check(fixture({ error })), error);
});
