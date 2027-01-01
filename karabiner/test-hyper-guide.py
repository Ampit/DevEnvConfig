from pathlib import Path
import copy
import json
import shutil
import subprocess
import sys
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parent


def generate(root, settings=None):
    target = root / 'karabiner'
    target.mkdir()
    for pattern in ('*.ts', 'hyper-guide.py'):
        for source in SOURCE.glob(pattern):
            shutil.copy2(source, target / source.name)
    (target / 'node_modules').symlink_to(SOURCE / 'node_modules', target_is_directory=True)
    if settings is not None:
        (root / 'local').mkdir()
        (root / 'local/keyboard.json').write_text(json.dumps(settings))
    subprocess.run([str(target / 'node_modules/.bin/tsm'), 'rules.ts'], cwd=target,
                   check=True, capture_output=True)
    result = subprocess.run([sys.executable, 'hyper-guide.py'], cwd=target,
                            capture_output=True, text=True)
    return result, target


def oh_shortcut(manipulator):
    return manipulator.get('from', {}).get('key_code') == 'h' and any(
        condition.get('name') == 'hyper_sublayer_o' and condition.get('value') == 1
        for condition in manipulator.get('conditions', [])
    )


class LocalKeyboardTest(unittest.TestCase):
    def test_work_removal_preserves_every_other_mapping_and_shared_receiver(self):
        with tempfile.TemporaryDirectory() as personal, tempfile.TemporaryDirectory() as work:
            personal_result, personal_dir = generate(Path(personal))
            work_result, work_dir = generate(Path(work), {'remove': [['o', 'h']]})
            self.assertEqual(personal_result.returncode, 0, personal_result.stderr)
            self.assertEqual(work_result.returncode, 0, work_result.stderr)
            personal_config = json.loads((personal_dir / 'karabiner.json').read_text())
            work_config = json.loads((work_dir / 'karabiner.json').read_text())
            profile = personal_config['profiles'][0]
            self.assertIn({
                'identifiers': {'is_pointing_device': True, 'vendor_id': 9390, 'product_id': 6256},
                'ignore': False,
            }, profile['devices'])
            self.assertIn(
                {
                    'type': 'basic',
                    'from': {'pointing_button': 'button5', 'modifiers': {'optional': ['any']}},
                    'to': [],
                },
                [m for rule in profile['complex_modifications']['rules'] for m in rule['manipulators']],
            )
            expected = copy.deepcopy(personal_config)
            removed = 0
            for profile in expected['profiles']:
                for rule in profile['complex_modifications']['rules']:
                    before = rule['manipulators']
                    rule['manipulators'] = [m for m in before if not oh_shortcut(m)]
                    removed += len(before) - len(rule['manipulators'])
            self.assertEqual(removed, 1)
            self.assertEqual(work_config, expected)
            personal_guide = json.loads((personal_dir / 'hyper-guide-menu.json').read_text())
            work_guide = json.loads((work_dir / 'hyper-guide-menu.json').read_text())
            for guide in (personal_guide, work_guide):
                apps = {item['key']: item.get('app') for item in guide['o']['items']}
                self.assertEqual(apps['v'], 'Grok Build')
                self.assertEqual(apps['r'], 'Grok Bot')
                self.assertNotIn('Cursor', apps.values())
            expected_guide = copy.deepcopy(personal_guide)
            self.assertEqual(next(i['app'] for i in personal_guide['o']['items'] if i['key'] == 'h'), 'Google Chrome')
            expected_guide['o']['items'] = [i for i in expected_guide['o']['items'] if i['key'] != 'h']
            self.assertEqual(work_guide, expected_guide)
            self.assertEqual((work_dir / 'command-receiver.json').read_bytes(),
                             (personal_dir / 'command-receiver.json').read_bytes())

    def test_palette_is_optional_and_root_only(self):
        with tempfile.TemporaryDirectory() as root:
            base = Path(root)
            (base / 'local').mkdir()
            (base / 'local/skill-palette.lua').touch()
            result, target = generate(base)
            self.assertEqual(result.returncode, 0, result.stderr)
            rules = json.loads((target / 'karabiner.json').read_text())['profiles'][0]['complex_modifications']['rules']
            shortcut = rules[-1]['manipulators'][0]
            self.assertEqual(shortcut['from']['key_code'], 'p')
            self.assertEqual(shortcut['conditions'], rules[-2]['manipulators'][0]['conditions'])
            self.assertEqual(shortcut['from']['modifiers'], {'optional':['any']})
            self.assertNotIn('to_after_key_up', shortcut)
            self.assertEqual(len(shortcut['to']), 1)
            menu = json.loads((target / 'hyper-guide-menu.json').read_text())
            signals = menu['root']['signals']
            self.assertEqual(shortcut['to'], [signals['skills']])
            self.assertEqual(rules[-2]['manipulators'][0]['to_after_key_up'], [signals['toggle']])
            self.assertEqual(len({(s['key_code'], tuple(sorted(s['modifiers']))) for s in signals.values()}), 15)
            self.assertNotIn('/opt/homebrew/bin/hs', json.dumps(rules))
            for signal in signals.values():
                self.assertIs(signal['repeat'], False)
                self.assertEqual(len(signal['modifiers']), 1)
            held = set()
            for rule in rules:
                for m in rule['manipulators']:
                    for action in m.get('to', []):
                        var = action.get('set_variable', {}).get('name', '')
                        if var == 'hyper' or var.startswith('hyper_sublayer_'):
                            key = 'down' if var == 'hyper' else var.removeprefix('hyper_sublayer_')
                            held.add(key)
                            self.assertEqual(m['parameters']['basic.to_if_held_down_threshold_milliseconds'],500)
                            active = {'type':'variable_if','name':'guide_active','value':1}
                            waiting = [dict(active,value=0),dict(active,name='hyper')]
                            self.assertEqual(m['to_if_held_down'][0], dict(signals[key],conditions=waiting))
                            self.assertEqual(m['to_if_held_down'][1]['set_variable'], {'name':'guide_active','value':1})
                            if key == 'down':
                                self.assertTrue(all('set_variable' in t for t in m['to']))
                            else:
                                self.assertEqual(m['to'][-1], dict(signals[key],conditions=[active]))
                            release = signals['up' if key == 'down' else 'back']
                            self.assertIn(dict(release,conditions=[active]),m['to_after_key_up'])
                    if any(c.get('name') in ('hyper_sublayer_o','hyper_sublayer_i') and c.get('value')==1
                           for c in m.get('conditions',[])):
                        self.assertEqual(len(m['to']),1)
                        self.assertIs(m['to'][0]['repeat'],False)
            self.assertEqual(held, set(signals) - {'skills','toggle','up','back'})
            self.assertIn({'key':'p','label':'Search skills'}, menu['root']['items'])

    def test_dictation_signals_press_and_release_and_keeps_the_held_key(self):
        with tempfile.TemporaryDirectory() as root:
            result, target = generate(Path(root))
            self.assertEqual(result.returncode, 0, result.stderr)
            rules = json.loads((target / 'karabiner.json').read_text())['profiles'][0]['complex_modifications']['rules']
            keys = next(r for r in rules if r['description'].startswith('Dictation'))['manipulators']
            self.assertEqual(len(keys), 5)
            for m in keys:
                self.assertEqual(m['to'][0], {'key_code': 'f20', 'modifiers': ['left_control', 'left_shift']})
                self.assertEqual(len(m['to']), 2)
                self.assertEqual(m['to_after_key_up'], [
                    {'key_code': 'f20', 'modifiers': ['left_control', 'left_option', 'left_shift']}])
            self.assertEqual([m['to'][1]['key_code'] for m in keys[:3]], [m['from']['key_code'] for m in keys[:3]])
            receiver = json.loads((target / 'command-receiver.json').read_text())
            chords = [(b['key'], tuple(sorted(b['receiverModifiers']))) for b in receiver]
            self.assertEqual(len(chords), len(set(chords)))

    def test_malformed_removal_fails_before_writing_guide(self):
        with tempfile.TemporaryDirectory() as root:
            result, target = generate(Path(root), {'remove': ['o.h']})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn('[layer, key] pairs', result.stderr)
            self.assertFalse((target / 'hyper-guide-menu.json').exists())


if __name__ == '__main__':
    unittest.main()
