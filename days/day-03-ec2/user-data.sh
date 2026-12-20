#!/usr/bin/env bash
# Run on the EC2 instance during first boot, not the reader’s local terminal.
set -euo pipefail
# Capture the bootstrap output in a dedicated instance log as well as cloud-init output.
exec > >(tee -a /var/log/shop-bootstrap.log) 2>&1

# EC2 first-boot user data, intended for Amazon Linux 2023.
# Choose the package manager supplied by the Amazon Linux AMI.
if command -v dnf >/dev/null 2>&1; then
  # Install Nginx on Amazon Linux 2023.
  dnf install -y nginx
elif command -v yum >/dev/null 2>&1; then
  # Install Nginx on a compatible yum-based AMI.
  yum install -y nginx
else
  echo 'This example requires a dnf/yum-compatible AMI' >&2
  exit 1
fi

# Match the catalogue and /healthz used throughout Days 6 and 7.
# Ensure the Nginx document root exists.
mkdir -p /usr/share/nginx/html
# Write the small Shop catalogue served by the instance.
cat > /usr/share/nginx/html/index.html <<'HTML'
<h1>Shop</h1><p>Keyboard - £49</p><p>Mouse - £25</p><p>Monitor - £189</p>
HTML
# Create the plain health-check file.
printf 'ok\n' > /usr/share/nginx/html/healthz

# Use the AMI-provided Nginx configuration rather than rewriting nginx.conf.
# Reject an invalid Nginx configuration before starting the service.
nginx -t
# Start the service now and enable it for future boots.
systemctl enable --now nginx
# Check the actual application can serve a local request.
curl -fsS http://127.0.0.1/ >/dev/null
# Check the local health endpoint and print its response.
curl -fsS http://127.0.0.1/healthz
