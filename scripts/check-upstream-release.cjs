// Used by actions/github-script. Only published X.Y.Z releases count as complete;
// drafts left by a failed publication must remain eligible for another attempt.
function stableVersion(release) {
  if (!release || release.draft || release.prerelease) return null;
  const match = /^v?((?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*))$/.exec(release.tag_name);
  return match ? match[1] : null;
}

function compareVersions(left, right) {
  const a = left.split('.').map(BigInt);
  const b = right.split('.').map(BigInt);
  for (let i = 0; i < 3; i++) {
    if (a[i] !== b[i]) return a[i] > b[i] ? 1 : -1;
  }
  return 0;
}

function selectVersion(upstream, localReleases) {
  const version = stableVersion(upstream);
  if (!version) return '';
  const alreadyPublished = localReleases.some(release => {
    const localVersion = stableVersion(release);
    return localVersion && compareVersions(localVersion, version) >= 0;
  });
  return alreadyPublished ? '' : version;
}

async function check({ github, context, core }) {
  let upstream;
  try {
    ({ data: upstream } = await github.rest.repos.getLatestRelease({
      owner: 'ecmwf', repo: 'eccodes',
    }));
  } catch (error) {
    if (error.status !== 404) throw error;
    core.info('No published upstream release found.');
    core.setOutput('version', '');
    return;
  }

  const localReleases = await github.paginate(github.rest.repos.listReleases, {
    ...context.repo, per_page: 100,
  });
  const version = selectVersion(upstream, localReleases);
  core.setOutput('version', version);
  core.info(version ? `Build and publish ecCodes ${version}.` : 'No newer stable release to publish.');
}

module.exports = check;
module.exports.selectVersion = selectVersion;
