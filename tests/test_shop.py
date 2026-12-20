from pathlib import Path
import json
import os
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class RepoTests(unittest.TestCase):
    def test_shop_home(self):
        self.assertIn('Keyboard - £49', (ROOT / 'assets/shop/index.html').read_text())
        self.assertIn('Mouse - £25', (ROOT / 'days/day-03-ec2/user-data.sh').read_text())
    def test_health_endpoint(self):
        self.assertIn('/healthz', (ROOT / 'days/day-03-ec2/user-data.sh').read_text())
    def test_cw_groups(self):
        config = json.loads((ROOT / 'days/day-08-monitoring/cloudwatch-agent.json').read_text())
        groups = config['logs']['logs_collected']['files']['collect_list']
        self.assertEqual(len(groups), 2)
        self.assertTrue(all(x['retention_in_days'] == 3 for x in groups))
    def test_day9_template_progression(self):
        directory = ROOT / 'days/day-09-infrastructure-as-code/templates'
        for name in ('01-baseline.yml','02-parameterised.yml','03-suspend-versioning.yml'):
            self.assertTrue((directory / name).is_file())
        self.assertIn('Status: Suspended', (directory / '03-suspend-versioning.yml').read_text())
    def test_inventory_read_only(self):
        s = (ROOT / 'validation/inventory-resources.sh').read_text()
        self.assertNotIn('delete-', s)
        self.assertNotIn('terminate-', s)

    def test_documented_bash_examples(self):
        # Parse every fenced Bash example without running any AWS or Linux commands.
        docs = [ROOT / 'README.md', ROOT / 'VALIDATION.md',
                *ROOT.glob('days/*/README.md'), *ROOT.glob('docs/*.md'),
                ROOT / 'validation/README.md']
        fence = re.compile(r'^([ ]*)```bash\n(.*?)^\1```[ \t]*$', re.M | re.S)
        count = 0
        for path in docs:
            source = path.read_text()
            blocks = list(fence.finditer(source))
            self.assertEqual(len(blocks), len(re.findall(r'^ *```bash$', source, re.M)), path)
            for match in blocks:
                count += 1
                with self.subTest(file=str(path), block=count):
                    check = subprocess.run(['bash', '-n'], input=match.group(2),
                                           text=True, capture_output=True)
                    self.assertEqual(check.returncode, 0, check.stderr)
        self.assertGreater(count, 20)

    def test_creation_helpers_preview_and_cancel(self):
        # A fake AWS executable records calls; credentials and AWS network access are unnecessary.
        helpers = [
            'days/day-02-iam-and-cli/create-lab-user.sh',
            'days/day-03-ec2/create-instance.sh',
            'days/day-05-vpc/create-network.sh',
        ]
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / 'aws-calls'
            fake = Path(tmp) / 'aws'
            fake.write_text('#!/usr/bin/env bash\nprintf "%s\\n" "$*" >> "$MOCK_AWS_LOG"\n')
            fake.chmod(0o755)
            env = dict(os.environ, PATH=tmp + os.pathsep + os.environ['PATH'],
                       MOCK_AWS_LOG=str(log), AWS_REGION='eu-west-2',
                       AMI_ID='ami-example', SUBNET_ID='subnet-example',
                       SECURITY_GROUP_ID='sg-example', INSTANCE_PROFILE_NAME='example',
                       LAB_USER_NAME='example-lab-user', VPC_CIDR='10.20.0.0/16')
            for helper in helpers:
                for args, answer in [([], ''), (['--create'], 'CANCEL\n')]:
                    with self.subTest(helper=helper, args=args):
                        log.write_text('')
                        result = subprocess.run(['bash', str(ROOT / helper), *args],
                                                input=answer, text=True, capture_output=True, env=env)
                        self.assertEqual(result.returncode, 1 if args else 0, result.stderr)
                        # Preview/cancel may check identity but must never submit a create call.
                        calls = log.read_text().splitlines()
                        self.assertTrue(all(call.startswith('sts get-caller-identity') for call in calls), calls)

if __name__ == '__main__': unittest.main()
