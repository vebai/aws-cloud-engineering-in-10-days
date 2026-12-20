# Prerequisite tools — installation and verification

**Where to run:** Your local macOS/Linux terminal. AWS CloudShell already includes several tools; check versions before installing. Installation commands do not create AWS resources. Follow your organisation's approved installation policy. Avoid `curl ... | bash` installer pipelines you have not reviewed.

## 1. macOS (Homebrew)

First check what is installed:
```bash
# Show which executables your shell resolves.
command -v curl git python3 aws || true
# Report the installed HTTP client version.
curl --version
# Report the installed Git version.
git --version
# Report the active Python interpreter version.
python3 --version
# Confirm AWS CLI v2 is available.
aws --version
```

On a Mac with Homebrew installed:
```bash
# Refresh Homebrew package metadata.
brew update
# Install the CLI and supporting local tools.
brew install curl git python awscli unzip
```

macOS includes `/usr/bin/curl`, which is usually sufficient; Homebrew may install another `curl` later on your `PATH`. If `brew` is missing, see the installation steps at https://brew.sh/ and read them before execution, or install Git, Python and AWS CLI from their official sites. The repository uses standard Bash features; the system Bash 3.2 is sufficient.

Verify binaries actually used:
```bash
# Show which executables your shell resolves.
command -v curl git python3 aws
# Report the installed HTTP client version.
curl --version
# Report the installed Git version.
git --version
# Report the active Python interpreter version.
python3 --version
# Confirm AWS CLI v2 is available.
aws --version
```

If a previous virtual environment is broken (`(.venv)` and a missing Python executable), run `deactivate 2>/dev/null || true`, then `hash -r`. Do not create a virtual environment for these built-in `unittest` tests.

## 2. Ubuntu / Debian

```bash
# Refresh APT package metadata.
sudo apt-get update
# Install local tools and certificates.
sudo apt-get install -y ca-certificates curl unzip git python3
# Report the installed HTTP client version.
curl --version
# Report the installed Git version.
git --version
# Report the active Python interpreter version.
python3 --version
```

Install **AWS CLI v2** using AWS's official package (choose the correct CPU architecture):
```bash
# Identify the CPU architecture before downloading the AWS CLI installer.
uname -m
```

For `x86_64`:
```bash
# Download the official AWS CLI v2 installer for x86_64.
curl -fL 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o /tmp/awscliv2.zip
```
For `aarch64` / `arm64`:
```bash
# Download the official AWS CLI v2 installer for ARM64.
curl -fL 'https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip' -o /tmp/awscliv2.zip
```

Then, for **either** architecture:
```bash
# Move to the temporary installer directory.
cd /tmp
# Extract the downloaded installer archive.
unzip -q -o awscliv2.zip -d awscli-install
# Install or update the AWS CLI from the extracted package.
sudo ./awscli-install/aws/install --update
# Confirm AWS CLI v2 is available.
aws --version
```

If you have an AWS CLI installed through another package manager, do not mix upgrades: remove conflicting installations or use the supported update mechanism for that installation. Official installation details: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html . For high-assurance environments, verify the AWS installer signature using AWS's documented PGP procedure before installing.

## 3. Fedora / RHEL-family Linux

```bash
# Install certificates and local command-line tools.
sudo dnf install -y ca-certificates curl unzip git python3
```

Install AWS CLI v2 using the same AWS Linux ZIP procedure above, choosing the architecture returned by `uname -m`.

## 4. Optional: CloudFormation linting

The repository validates YAML syntax with Ruby where present, but that does **not** prove CloudFormation semantics. Optional `cfn-lint` can be installed in a separate Python environment with `pipx` (https://github.com/aws-cloudformation/cfn-lint):
```bash
# Confirm the optional CloudFormation linter is installed.
cfn-lint --version
# Lint the specified CloudFormation templates without deploying them.
cfn-lint days/day-09-infrastructure-as-code/*.yaml days/day-09-infrastructure-as-code/templates/*.yml
```

If `cfn-lint` is absent, follow the project's supported installation instructions; do not assume it is installed globally. You can also use AWS CLI `cloudformation validate-template` after authentication (a non-deploying API call).

## 5. Confirm your terminal is ready

Return to your repository root:
```bash
# Check that your shell is in the cloned repository root.
pwd
# Run offline source checks without calling AWS.
./validation/validate-repo.sh
# Run the standard-library tests for the reader assets.
python3 -m unittest discover -s tests -v
```

Next: [AWS identity and Region setup](setup.md). `curl` tests **HTTP endpoints**; it is not used for AWS authentication.
