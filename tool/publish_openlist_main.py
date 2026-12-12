"""Publish signed OpenList artifacts from main; never execute feature-branch code."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import urllib.parse
import zipfile
from datetime import date

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import release

REPO = release.REPO
BRANCH = release.OPENLIST_BRANCH
RECOVERY_RUN = 48960343396
RECOVERY_SHA = '9661a46b02d9074a3c610c55f5d6f4187af3d352'
RECOVERY_ARTIFACT = 16611416971
RECOVERY_DIGEST = '152fbd585e0bf83750e6e109e172e454b84d217330e07eb01278c1ae10befa05'
FILES = {'sylphy-music-arm64-v8a.apk', 'sylphy-music-openlist-source.zip', 'SHA256SUMS.txt'}
ADMIN_ONLY = {'release.py', '.github/workflows/openlist-release.yml',
              '.github/workflows/openlist-release-recovery.yml'}
TOKEN = os.environ['GH_TOKEN']


def git(*args, cwd=None):
    return release.run(['git', *args], True, cwd=cwd).stdout.strip()


def gh(path):
    return json.loads(subprocess.check_output(['gh', 'api', path]))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def main():
    run_id = int(os.environ['BUILD_RUN'])
    prefix = f'repos/{REPO}'
    recovery = run_id == RECOVERY_RUN
    run = gh(f'{prefix}/actions/runs/{run_id}')
    source = run['head_sha']
    require(re.fullmatch(r'[0-9a-f]{40}', source), 'Invalid source SHA')
    require(run['head_branch'] == BRANCH and run['head_repository']['full_name'] == REPO,
            'Unexpected source repository or branch')
    require(run['path'].split('@')[0] == '.github/workflows/openlist-release.yml', 'Unexpected build workflow')
    require(run['status'] == 'completed', 'Build is not completed')
    if recovery:
        require(source == RECOVERY_SHA, 'Recovery source mismatch')
        jobs = gh(f'{prefix}/actions/runs/{run_id}/jobs?per_page=100')['jobs']
        require(any(j['name'] == 'sign' and j['conclusion'] == 'success' for j in jobs), 'Recovery signing failed')
    else:
        require(run['conclusion'] == 'success', 'Build failed')
    artifacts = gh(f'{prefix}/actions/runs/{run_id}/artifacts?per_page=100')['artifacts']
    signed = [a for a in artifacts if a['name'] == 'openlist-signed' and not a['expired']]
    if not signed and not recovery:
        print('No publish-request artifact; build-only run.')
        return 0
    require(len(signed) == 1, 'Expected one signed artifact')
    artifact = signed[0]
    digest = artifact['digest']
    require(re.fullmatch(r'sha256:[0-9a-f]{64}', digest), 'Artifact digest unavailable')
    if recovery:
        require(artifact['id'] == RECOVERY_ARTIFACT and digest == 'sha256:' + RECOVERY_DIGEST,
                'Recovery artifact mismatch')

    git('fetch', 'origin', f'refs/heads/{BRANCH}:refs/remotes/origin/{BRANCH}', 'main')
    head = git('rev-parse', f'origin/{BRANCH}')
    release.run(['git', 'merge-base', '--is-ancestor', source, head])
    changed = set(git('diff', '--name-only', source, head).splitlines())
    require(not (changed - ADMIN_ONLY - {'version.json', 'version-openlist.json'}), 'Application source changed after build; rebuild required')
    pubspec = git('show', f'{source}:pubspec.yaml')
    v = release.PUB_VERSION.search(pubspec)
    require(v and release.OPENLIST_VERSION.fullmatch(v[1]), 'Not an OpenList version')
    version, build = v[1], int(v[2])
    notes_path = f'docs/releases/{version}.md'
    notes = subprocess.check_output(['git', 'show', f'{source}:{notes_path}'], text=True)
    require(notes.strip(), 'Missing release notes')
    tag = f'v{version}+{build}'
    for filename in changed & {'version.json', 'version-openlist.json'}:
        feature_latest = json.loads(git('show', f'{head}:{filename}'))['latest']
        require((feature_latest['version'], feature_latest['build']) == (version, build),
                'Feature manifest changed to a different release')
    main_root = release.ROOT
    main_manifest = main_root / 'version-openlist.json'
    previous = release.read_manifest(main_manifest)
    old = previous['latest']
    if old['version'] == version and old['build'] == build:
        print('Already delivered on main; verify feature manifests before exiting.')
        for name in ('version-openlist.json', 'version.json'):
            require(json.loads(git('show', f'{head}:{name}'))['latest'] == old,
                    'Feature manifest not synchronized; maintenance required')
        return 0
    require(build > old['build'] and release.release_order({'version': version, 'build': build}) > release.release_order(old),
            'Release is not newer than main manifest')
    ordinary = gh(f'{prefix}/releases/latest')['tag_name']

    with tempfile.TemporaryDirectory(prefix='openlist-publish-', dir=os.environ['RUNNER_TEMP']) as tmp:
        root = Path(tmp)
        archive = root / 'artifact.zip'
        with archive.open('wb') as out:
            subprocess.run(['gh', 'api', f'{prefix}/actions/artifacts/{artifact["id"]}/zip'], stdout=out, check=True)
        require('sha256:' + release.digest(archive) == digest, 'Artifact digest mismatch')
        output = root / 'release'
        output.mkdir()
        with zipfile.ZipFile(archive) as z:
            names = z.namelist()
            # apksigner also writes a v4 detached signature. Historical releases
            # include only the APK, matching source ZIP and checksum manifest.
            optional = {'sylphy-music-arm64-v8a.apk.idsig'}
            require(FILES.issubset(names) and set(names).issubset(FILES | optional)
                    and len(names) == len(set(names)), 'Unexpected artifact files: ' + repr(names))
            for name in FILES:
                with z.open(name) as src, (output / name).open('wb') as dst:
                    import shutil
                    shutil.copyfileobj(src, dst)
        expected = {}
        for line in (output / 'SHA256SUMS.txt').read_text().splitlines():
            checksum, name = line.split('  ', 1)
            require(name in FILES - {'SHA256SUMS.txt'} and name not in expected, 'Unexpected checksum entry')
            require(re.fullmatch(r'[0-9a-f]{64}', checksum), 'Invalid checksum')
            expected[name] = checksum
        require(set(expected) == FILES - {'SHA256SUMS.txt'}, 'Incomplete checksums')
        for name, checksum in expected.items():
            require(release.digest(output / name) == checksum, 'Artifact file hash mismatch: ' + name)
        with zipfile.ZipFile(output / 'sylphy-music-openlist-source.zip') as z:
            require(z.read('SylphyMusic/pubspec.yaml').decode().strip() == pubspec.strip(), 'Source archive version mismatch')
            required = {'OpenList/go.mod', 'OpenList/go.sum', 'OpenList/openlistlib/bridge.go',
                        'OpenList/public/dist/index.html', 'SylphyMusic/pubspec.yaml'}
            require(required.issubset(z.namelist()), 'Incomplete source archive')
            require(any(re.fullmatch(r'OpenList-Frontend-[A-Za-z0-9._-]+-source\.tar\.gz', n) for n in z.namelist()),
                    'Missing frontend source')
            require(z.testzip() is None, 'Corrupt source archive')
        tools = Path(os.environ['ANDROID_HOME']) / 'build-tools/36.0.0'
        apk = output / 'sylphy-music-arm64-v8a.apk'
        release.run([sys.executable, 'tool/verify_android_signing.py', '--apksigner', tools / 'apksigner', apk])
        badging = subprocess.check_output([str(tools / 'aapt'), 'dump', 'badging', str(apk)], text=True)
        require(f"package: name='com.ymltsh.sylphymusic.openlist' versionCode='{build + 2000}' versionName='{version}'" in badging,
                'Wrong APK package or version')
        require(git('ls-remote', 'origin', f'refs/heads/{BRANCH}').split()[0] == head, 'Feature branch advanced')
        require(git('ls-remote', 'origin', 'refs/heads/main').split()[0] == git('rev-parse', 'HEAD'), 'Main advanced')

        # The release tag identifies a main distribution record, not the
        # application's feature-branch source. The full source archive and
        # exact build commit are independently preserved and verified.
        provenance_path = f'docs/releases/openlist-provenance/{tag}.json'
        provenance_file = main_root / provenance_path
        provenance = {
            'channel': 'openlist', 'version': version, 'build': build,
            'source_branch': BRANCH, 'source_commit': source,
            'build_run_id': run_id, 'artifact_id': artifact['id'],
            'artifact_sha256': digest.removeprefix('sha256:'),
            'files_sha256': {**expected, 'SHA256SUMS.txt': release.digest(output / 'SHA256SUMS.txt')},
            'tag_role': 'main distribution record; corresponding application source is the OpenList source ZIP',
        }
        if provenance_file.exists():
            require(json.loads(provenance_file.read_text()) == provenance, 'Existing distribution record differs')
        else:
            provenance_file.parent.mkdir(parents=True, exist_ok=True)
            provenance_file.write_text(json.dumps(provenance, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
            release.run(['git', 'add', '--', provenance_path])
            release.run(['git', 'commit', '--only', '-m', f'Record OpenList distribution {tag} [skip ci]', '--', provenance_path])
            release.run(['git', 'push', 'origin', 'HEAD:refs/heads/main'])
        anchor = git('rev-parse', 'HEAD')
        ref = 'refs/tags/' + tag
        observed = git('ls-remote', 'origin', ref, ref + '^{}').splitlines()
        if not observed:
            require(git('ls-remote', 'origin', 'refs/heads/main').split()[0] == anchor, 'Main advanced before tag creation')
            release.run(['git', 'push', 'origin', f'{anchor}:{ref}'])
            observed = git('ls-remote', 'origin', ref, ref + '^{}').splitlines()
        require(bool(observed), 'Distribution tag not visible')
        tagged = observed[-1].split()[0]
        release.run(['git', 'fetch', 'origin', ref])
        release.run(['git', 'merge-base', '--is-ancestor', tagged, 'HEAD'])
        require(json.loads(git('show', f'{tagged}:{provenance_path}')) == provenance,
                'Distribution tag does not identify the verified build')
        print(f'Distribution tag {tag}: {tagged}; application source: {source}', flush=True)

        latest = {'version': version, 'build': build,
                  'name': f'风灵音乐 OpenList-Lite 特别版 {version} (arm64-v8a)',
                  'date': date.today().isoformat(), 'notes': notes,
                  'urls': {'android_arm64': f'https://github.com/{REPO}/releases/download/{urllib.parse.quote(tag, safe="")}/sylphy-music-arm64-v8a.apk'},
                  'page': f'https://github.com/{REPO}/releases/tag/{urllib.parse.quote(tag, safe="")}'}
        hashes = {**expected, 'SHA256SUMS.txt': release.digest(output / 'SHA256SUMS.txt')}
        # Query all pages, including drafts, so a failed upload can resume.
        existing = json.loads(subprocess.check_output(['gh', 'api', '--paginate', '--slurp', f'{prefix}/releases?per_page=100']))
        matches = [r for page in existing for r in page if r['tag_name'] == tag]
        require(len(matches) <= 1, 'Duplicate release tag')
        if matches:
            remote = matches[0]
            require(remote['prerelease'] and remote['name'] == latest['name'] and remote['body'] == notes,
                    'Existing release metadata differs')
        else:
            # The main distribution tag already exists and identifies the exact artifact.
            remote = release.api('POST', '/' + prefix + '/releases', TOKEN,
                                 {'tag_name': tag, 'target_commitish': 'main', 'name': latest['name'], 'body': notes,
                                  'draft': True, 'prerelease': True})
        assets = {a['name']: a for a in remote['assets']}
        require(set(assets).issubset(hashes), 'Unexpected existing release attachments')
        for name, checksum in hashes.items():
            asset = assets.get(name)
            if asset is None:
                require(remote['draft'], 'Published release is missing an attachment')
                asset = release.api('POST', remote['upload_url'].split('{')[0] + '?name=' + urllib.parse.quote(name),
                                    TOKEN, upload=output / name)
            require(asset['size'] == (output / name).stat().st_size and asset.get('digest') == 'sha256:' + checksum,
                    'Remote attachment integrity mismatch: ' + name)
        if remote['draft']:
            release.api('PATCH', '/' + prefix + f'/releases/{remote["id"]}', TOKEN, {'draft': False, 'make_latest': 'false'})
        release.verify_published_release(TOKEN, tag, latest, output, hashes, prerelease=True)
        require(gh(f'{prefix}/releases/latest')['tag_name'] == ordinary, 'Ordinary Latest changed')

        feature_root = root / 'feature'
        release.run(['git', 'worktree', 'add', '-B', BRANCH, feature_root, head])
        try:
            targets = [(feature_root, BRANCH, ('version-openlist.json', 'version.json')),
                       (main_root, 'main', ('version-openlist.json',))]
            release.check_publish_targets(targets, no_push=False)
            data = json.dumps(release.manifest(previous, latest), ensure_ascii=False, indent=2) + '\n'
            # Publish legacy feature manifest and independent main manifest only.
            for checkout, branch, paths in targets:
                for path in paths:
                    (checkout / path).write_text(data, encoding='utf-8')
                release.run(['git', 'add', '--', *paths], cwd=checkout)
                if git('diff', '--cached', '--name-only', '--', *paths, cwd=checkout):
                    release.run(['git', 'commit', '--only', '-m', f'Update OpenList manifest to {tag} [skip ci]', '--', *paths], cwd=checkout)
                    release.run(['git', 'push', 'origin', f'HEAD:refs/heads/{branch}'], cwd=checkout)
            return release.check_manifest_delivery(targets, latest, openlist=True)
        finally:
            release.run(['git', 'worktree', 'remove', '--force', feature_root])


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (ValueError, OSError, KeyError, subprocess.CalledProcessError, zipfile.BadZipFile) as exc:
        print(f'OpenList publish stopped: {exc}', file=sys.stderr)
        sys.exit(1)
