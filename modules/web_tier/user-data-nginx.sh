#!/bin/bash
set -euxo pipefail

dnf update -y
dnf install -y nginx
cat > /usr/share/nginx/html/index.html <<'HTML'
<!doctype html>
<html>
  <head><title>Auto-healing web tier</title></head>
  <body>
    <h1>Welcome from the auto-healing web tier</h1>
    <p>This page is served by NGINX on an EC2 Auto Scaling Group instance.</p>
  </body>
</html>
HTML
systemctl enable nginx
systemctl restart nginx
