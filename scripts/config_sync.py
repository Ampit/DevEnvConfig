"""Apply published dotfiles conservatively; never publish or discard local edits."""
import datetime
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def run(args, **kwargs):
    return subprocess.run(args, check=True, capture_output=True, text=True, **kwargs).stdout.strip()


def git(repo, *args):
    return run(['git', '-C', str(repo), *args])


def digest(data):
    return hashlib.sha256(data).hexdigest()


def current(path):
    if path.is_symlink():
        raise RuntimeError('Symlink destination requires manual review: ' + str(path))
    return path.read_bytes() if path.exists() else None


def target(home, name):
    rel = Path(name)
    if rel.is_absolute() or '..' in rel.parts:
        raise RuntimeError('Unsafe configuration destination: ' + name)
    p = home / rel
    for parent in [p, *p.parents]:
        if parent == home:
            break
        if parent.is_symlink():
            raise RuntimeError('Symlink path requires manual review: ' + str(parent))
    return p


def atomic(path, data, mode=0o600):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(prefix='.fleet-', dir=path.parent)
    try:
        with os.fdopen(fd, 'wb') as stream:
            stream.write(data)
        os.chmod(name, mode)
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)


def busy(names):
    lines = run(['ps', '-axo', 'uid=,comm=']).splitlines()
    result = []
    for line in lines:
        fields = line.strip().split(None, 1)
        if len(fields) == 2 and fields[0] == str(os.getuid()):
            name = Path(fields[1]).name.lower()
            if any(n.lower() in name for n in names):
                result.append(name)
    return sorted(set(result))


def affected(names):
    tools = set()
    for name in names:
        if 'nvim/' in name:
            tools.update(['nvim', 'neovide'])
        if 'btop/' in name:
            tools.add('btop')
        if 'lazygit/' in name:
            tools.add('lazygit')
        if name.startswith(('karabiner/', 'hammerspoon/')):
            tools.update(['karabiner', 'hammerspoon'])
    return tools


def desired_linux(repo):
    files = git(repo, 'ls-files').splitlines()
    mapping = {}
    exact = {
        'btop/btop.conf': '.config/btop/btop.conf',
        'starship.toml': '.config/starship.toml',
        'linux/zshrc': '.zshrc',
        'linux/zshenv': '.zshenv',
        'linux/tmux.conf': '.tmux.conf',
        'linux/lazygit.yml': '.config/lazygit/config.yml',
    }
    for name in files:
        if name.startswith(('nvim/', 'btop/themes/')):
            destination = '.config/' + name
        elif name in exact:
            destination = exact[name]
        else:
            continue
        p = repo / name
        if p.is_symlink() or not p.is_file():
            raise RuntimeError('Shared configuration must be a regular file: ' + name)
        mapping[destination] = p.read_bytes()
    if '.config/nvim/init.lua' not in mapping:
        raise RuntimeError('Shared Neovim configuration missing')
    return mapping


def desired_agent_rules(repo, home, host, ref=None):
    """Render only the versioned, non-secret workflow into global entry points."""
    if host not in ('devbox', 'work-mac', 'personal-mac'):
        raise RuntimeError('Unknown guidance host: ' + host)
    files = set(git(repo, 'ls-files').splitlines()) if ref is None else {
        line.split('\t', 1)[1] for line in git(repo, 'ls-tree', '-r', ref, '--', 'agents').splitlines()
        if line.startswith(('100644 blob ', '100755 blob '))
    }
    source = 'agents/workflow.md'
    if source not in files:
        return {}
    host_source = 'agents/hosts/' + ('devbox.md' if host == 'devbox' else 'macos.md')
    sections = []
    for name in (source, host_source):
        p = repo / name
        if name not in files or (ref is None and (p.is_symlink() or not p.is_file())):
            raise RuntimeError('Guidance source must be a tracked regular file: ' + name)
        text = p.read_text() if ref is None else subprocess.check_output(
            ['git', '-C', str(repo), 'show', ref + ':' + name], text=True)
        if not text.strip():
            raise RuntimeError('Empty guidance source: ' + name)
        sections.append(text.rstrip())
    text = '\n\n'.join(sections).replace('{{HOME}}', str(home)) + '\n'
    if '{{' in text or '\x00' in text:
        raise RuntimeError('Invalid guidance template')
    override = current(target(home, '.codex/AGENTS.override.md'))
    if override and override.strip():
        raise RuntimeError('Global Codex override is active; inspect before updating guidance')
    names = ['AGENTS.md', '.codex/AGENTS.md', '.claude/CLAUDE.md', '.gemini/GEMINI.md']
    for profile in ('.claude-speer', '.claude-personal'):
        if target(home, profile).is_dir():
            names.append(profile + '/CLAUDE.md')
    for directory, name in (
        ('.config/opencode', 'AGENTS.md'),
        ('.pi/agent', 'AGENTS.md'),
        ('.copilot', 'copilot-instructions.md'),
    ):
        if target(home, directory).is_dir():
            names.append(directory + '/' + name)
    rendered = {name: text.encode() for name in names}
    artifact_rule = next((part for part in text.split('\n- ')
                          if part.startswith('**Register temporary artifacts you create.**')), '')
    artifact_rule = artifact_rule.split('\n\n', 1)[0].replace('\n  ', '\n')
    if artifact_rule and target(home, '.cursor').is_dir():
        rendered['.cursor/rules/fleet-artifacts.mdc'] = (
            '---\ndescription: Fleet temporary artifact ownership\nalwaysApply: true\n---\n\n'
            + artifact_rule + '\n').encode()
    # T3/ancestor discovery can include ~/AGENTS.md as well as the provider's
    # native global file. Keep one full copy per provider and a small fallback.
    rendered['AGENTS.md'] = (
        '# Shared workflow entry point\n\n'
        'The shared workflow is installed in each provider global file:\n'
        '- Codex: ' + str(home / '.codex/AGENTS.md') + '\n'
        '- Claude Code: ' + str(home / '.claude/CLAUDE.md') + '\n'
        '- Gemini: ' + str(home / '.gemini/GEMINI.md') + '\n\n'
        'If the shared workflow is already in context, do not load another copy.\n'
        'Otherwise read ' + str(home / '.claude/CLAUDE.md') + ' once, including\n'
        'when using a provider without a native global instructions file.\n'
        + ('Register temporary outputs with ' + str(home / '.local/bin/fleet') + ' artifact.\n'
           'Remove only your own verified disposable scratch before handoff. Preserve evidence and report leftovers.\n' if artifact_rule else '') +
        'Edit DevEnvConfig agents/workflow.md and agents/hosts/; Fleet sync\n'
        'generates these installed files. Do not edit them directly.\n'
    ).encode()
    return rendered


def matching_prefix(data, expected):
    """Find an exact previously managed prefix without trusting edited instructions."""
    if len(data) > 262144:
        return None
    h = hashlib.sha256()
    size = 0
    for line in data.splitlines(keepends=True):
        h.update(line)
        size += len(line)
        if h.hexdigest() == expected:
            return size
    return None


def synchronize_agent_rules(repo, home, host, old, report, state, commit, ref=None, preserve_appends=False):
    desired = desired_agent_rules(repo, home, host, ref)
    if not desired and not old.get('agent_managed'):
        return
    previous = dict(old.get('agent_managed', {}))
    base_lengths = {name: len(data) for name, data in desired.items()}
    for name in desired.keys() & previous.keys():
        before = current(target(home, name))
        if before is None:
            continue
        actual = digest(before)
        if actual == previous[name]:
            size = old.get('agent_base_lengths', {}).get(name, len(before))
        elif preserve_appends:
            prefix = matching_prefix(before, previous[name])
            if prefix is None:
                continue
            size = old.get('agent_base_lengths', {}).get(name, prefix)
            previous[name] = actual
        else:
            continue
        desired[name] += before[size:]
    batch = changes(home, desired, previous)
    if batch:
        # Drift checks run again immediately before the existing backup/apply path.
        batch = changes(home, desired, previous)
        backup = state / 'backups' / ('agents-' + datetime.datetime.now().strftime('%Y%m%dT%H%M%S%f'))
        apply_files(home, batch, backup)
        report['agent_backup'] = str(backup)
    report.update(agent_applied_commit=commit,
                  agent_managed={name: digest(data) for name, data in desired.items()},
                  agent_base_lengths=base_lengths,
                  agent_updated_files=len(batch))


def synchronize_rules_only(repo, home, host, ref, preserve_appends=False):
    state = home / '.local/state/fleet/config'
    state.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (state / 'lock').open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return {'agent_state': 'busy'}
        status_path = state / 'status.json'
        old = json.loads(status_path.read_text()) if status_path.exists() else {}
        report = dict(old)
        try:
            commit = git(repo, 'rev-parse', '--verify', ref + '^{commit}')
            synchronize_agent_rules(repo, home, host, old, report, state, commit,
                                    ref=commit, preserve_appends=preserve_appends)
            report.update(agent_state='current', agent_reason='Published guidance applied')
        except (RuntimeError, OSError, subprocess.SubprocessError) as exc:
            report.update(agent_state='needs-attention', agent_reason=str(exc))
        atomic(status_path, json.dumps(report, indent=2).encode())
        return report


def changes(home, desired, previous, bootstrap=False):
    result = {}
    for name in sorted(set(desired) | set(previous)):
        before = current(target(home, name))
        after = desired.get(name)
        if before == after:
            continue
        expected = previous.get(name)
        actual = digest(before) if before is not None else None
        if not bootstrap and ((name in previous and actual != expected) or
                              (name not in previous and before is not None)):
            raise RuntimeError('Local configuration changed; preserved: ' + name)
        result[name] = (before, after)
    return result


def validate(repo, desired):
    policy = json.loads((repo / 'config-policy.json').read_text())
    version = run(['nvim', '--version']).splitlines()[0]
    if not version.startswith('NVIM v' + policy['neovim_series'] + '.'):
        raise RuntimeError('Neovim binary does not match config-policy.json; tool upgrade required')
    for name, data in desired.items():
        if name.endswith('.json') and not name.endswith('.neoconf.json'):
            json.loads(data)
    with tempfile.TemporaryDirectory(prefix='fleet-validate-') as directory:
        root = Path(directory)
        for index, (name, data) in enumerate(desired.items()):
            p = root / str(index)
            p.write_bytes(data)
            if name.endswith('.lua'):
                code = 'assert(loadfile(' + json.dumps(str(p)) + '))'
                checker = root / 'check.lua'
                checker.write_text(code)
                run(['nvim', '--headless', '-u', 'NONE', '-l', str(checker)])
            if name in ('.zshrc', '.zshenv'):
                run(['zsh', '-n', str(p)])


def restore_plugins():
    code = '''local ok, err = pcall(function()
local lockpath=vim.fn.stdpath('config')..'/lazy-lock.json'
local original=vim.fn.readfile(lockpath)
local lock=vim.json.decode(table.concat(original,'\\n'))
require('lazy').restore({wait=true})
for name, pin in pairs(lock) do
 local head=vim.fn.system({'git','-C',vim.fn.stdpath('data')..'/lazy/'..name,'rev-parse','HEAD'}):gsub('%s+$','')
 assert(head==pin.commit,'Plugin revision mismatch: '..name)
end
local registry=package.loaded['mason-registry']
if registry then assert(vim.wait(120000,function()
 for _,pkg in ipairs(registry.get_installed_packages()) do if pkg:is_installing() then return false end end
 return true
end,100),'Mason still installing') end
vim.fn.writefile(original,lockpath)
end)
if not ok then print(err); vim.cmd('cquit 1') else vim.cmd('qa!') end'''
    run(['nvim', '--headless', '-c', 'lua ' + code], timeout=240)


def apply_files(home, batch, backup, plugin_change=False):
    backup.mkdir(parents=True, mode=0o700)
    info = {}
    for name, (before, after) in batch.items():
        p = target(home, name)
        info[name] = {'existed': before is not None, 'mode': p.stat().st_mode & 0o777 if p.exists() else 0o644}
        if before is not None:
            atomic(backup / name, before)
    atomic(backup / 'manifest.json', json.dumps(info, indent=2).encode())
    try:
        for name, (_, data) in batch.items():
            p = target(home, name)
            if data is None:
                p.unlink()
            else:
                atomic(p, data, info[name]['mode'])
        if plugin_change:
            restore_plugins()
    except Exception:
        for name, (before, _) in batch.items():
            p = target(home, name)
            if before is None:
                p.unlink(missing_ok=True)
            else:
                atomic(p, before, info[name]['mode'])
        if plugin_change:
            try:
                restore_plugins()
            except Exception as exc:
                raise RuntimeError('Config restored; plugin rollback needs attention: ' + str(exc))
        raise


def synchronize(repo, home, host, bootstrap=False, fetch=True, *, fetched_commit=None):
    state = home / '.local/state/fleet/config'
    state.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (state / 'lock').open('w') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return {'state': 'busy'}
        status_path = state / 'status.json'
        old = json.loads(status_path.read_text()) if status_path.exists() else {}
        report = {k: old[k] for k in ['applied_commit', 'managed', 'backup',
                                    'agent_applied_commit', 'agent_managed', 'agent_backup',
                                    'agent_base_lengths', 'agent_state', 'agent_reason'] if k in old}
        report.update(host=host, checked_at=datetime.datetime.now(datetime.timezone.utc).isoformat())
        try:
            if fetched_commit is not None:
                tracking = 'origin/main' if host == 'devbox' else 'devbox-config/main'
                if git(repo, 'rev-parse', tracking) != fetched_commit:
                    raise RuntimeError('Published revision changed during sync; retry')
                ref = fetched_commit
            elif fetch:
                if host == 'devbox':
                    git(repo, 'fetch', 'origin', 'main')
                    ref = 'origin/main'
                else:
                    git(repo, 'fetch', 'devbox-config', 'refs/remotes/origin/main:refs/remotes/devbox-config/main')
                    ref = 'devbox-config/main'
            else:
                ref = 'HEAD'
            desired_commit = git(repo, 'rev-parse', ref)
            report['desired_commit'] = desired_commit
            if git(repo, 'status', '--porcelain'):
                raise RuntimeError('Shared checkout has local changes; nothing overwritten')
            if git(repo, 'branch', '--show-current') != 'main':
                raise RuntimeError('Shared checkout is not on main; nothing overwritten')
            git(repo, 'merge-base', '--is-ancestor', 'HEAD', ref)
            incoming = git(repo, 'diff', '--name-only', 'HEAD', ref).splitlines()
            if host != 'devbox':
                # A pull changes live Mac config. Never cross this boundary while an affected app runs.
                active = busy(affected(incoming))
                if active:
                    report.update(state='pending', reason='Active apps: ' + ', '.join(active))
                elif incoming:
                    import configctl
                    if configctl.tracked_local() or any(configctl.local_path(p) for p in incoming):
                        raise RuntimeError('Machine-local paths need manual review')
                    if any(p.startswith(('karabiner/', 'hammerspoon/')) for p in incoming):
                        report.update(state='pending', reason='Keyboard changes require explicit configctl update')
                    else:
                        if any(p.startswith('nvim/') or p == 'config-policy.json' for p in incoming):
                            configctl.preflight(['neovim'])
                            incoming_policy = json.loads(git(repo, 'show', ref + ':config-policy.json'))
                            version = run(['nvim', '--version']).splitlines()[0]
                            if not version.startswith('NVIM v' + incoming_policy['neovim_series'] + '.'):
                                raise RuntimeError('Incoming Neovim version policy needs a tool upgrade')
                        backup = state / 'backups' / datetime.datetime.now().strftime('%Y%m%dT%H%M%S%f')
                        backup.mkdir(parents=True, mode=0o700)
                        atomic(backup / 'previous-commit', (git(repo, 'rev-parse', 'HEAD')+'\n').encode())
                        for name in incoming:
                            p = repo / name
                            if p.is_file() and not p.is_symlink():
                                atomic(backup / name, p.read_bytes())
                        git(repo, 'merge', '--ff-only', ref)
                        if 'nvim/lazy-lock.json' in incoming:
                            restore_plugins()
                        report.update(state='current', applied_commit=desired_commit, backup=str(backup), reason='Published configuration applied')
                else:
                    report.update(state='current', applied_commit=desired_commit, reason='No incoming changes')
            else:
                git(repo, 'merge', '--ff-only', ref)
                desired = desired_linux(repo)
                batch = changes(home, desired, old.get('managed', {}), bootstrap)
                active = busy(affected(batch))
                if active:
                    report.update(state='pending', reason='Active apps: ' + ', '.join(active))
                else:
                    if batch:
                        validate(repo, desired)
                        # Recheck drift and processes immediately before mutation.
                        batch = changes(home, desired, old.get('managed', {}), bootstrap)
                        if busy(affected(batch)):
                            raise RuntimeError('An affected app started during validation; retry later')
                        backup = state / 'backups' / datetime.datetime.now().strftime('%Y%m%dT%H%M%S%f')
                        lockname = '.config/nvim/lazy-lock.json'
                        plugin_change = lockname in batch and batch[lockname][0] is not None and json.loads(batch[lockname][0]) != json.loads(batch[lockname][1])
                        apply_files(home, batch, backup, plugin_change)
                        report['backup'] = str(backup)
                    report.update(state='current', applied_commit=desired_commit, managed={p:digest(data) for p,data in desired.items()}, reason=f'{len(batch)} configuration files updated')
            if report.get('state') == 'current':
                synchronize_agent_rules(repo, home, host, old, report, state, desired_commit)
                report.update(agent_state='current', agent_reason='Published guidance applied')
        except Exception as exc:
            report.update(state='needs-attention', reason=str(exc))
        atomic(status_path, json.dumps(report, indent=2).encode())
        return report
