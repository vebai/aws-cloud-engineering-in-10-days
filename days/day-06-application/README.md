# Day 6 — Prove the Shop application works

**Objective:** Verify the Shop service on EC2 and learn to separate application failures from network reachability failures.

**Where to run:** Commands below run **inside the EC2 Session Manager shell**, not your Mac. **Files:** [Shop HTML](../../assets/shop/index.html), [Nginx example](../../assets/shop/nginx-shop.conf), [EC2 bootstrap](../day-03-ec2/user-data.sh).

1. Connect to the EC2 instance through the Console (EC2 → Instances → select lab instance → Connect → Session Manager). The instance must be online in Systems Manager and have appropriate role/connectivity.
2. Establish and record the healthy baseline before stopping any service:
   ```bash
   # Show the actual remote operating-system user.
   whoami
   # Identify the remote EC2 host.
   hostname
   # Request the Shop catalogue directly from Nginx.
   curl -fsS http://127.0.0.1/
   # Verify the local health file responds successfully and contains ok.
   curl -fsS http://127.0.0.1/healthz
   # Inspect Nginx service status and recent service messages.
   sudo systemctl status nginx --no-pager
   # Inspect listening TCP sockets and the process using port 80.
   sudo ss -lntp | grep ':80'
   # Read the recent cloud-init bootstrap output.
   sudo tail -n 50 /var/log/cloud-init-output.log
   # Inspect recent Nginx errors.
   sudo tail -n 50 /var/log/nginx/error.log
   ```
   **Expected baseline:** `/healthz` returns `ok`, the catalogue contains the three products, Nginx is active and port 80 is listening. Stop and diagnose setup errors before injecting a fault.

3. **Controlled fault exercise (disposable lab instance only):** Run one line at a time inside SSM; avoid this on a shared service or while an ASG might replace the target.
   ```bash
   # Introduce the controlled service failure on the disposable instance.
   sudo systemctl stop nginx
   # Probe the failed endpoint with a bounded request; tolerate the expected failure.
   curl -v --max-time 5 http://127.0.0.1/healthz || true
   ```
   **Expected failure:** The local HTTP request normally reports connection refusal once Nginx stops. Record that observation, then restore the service even if the result differs.
   ```bash
   # Restore the Nginx service before any further exercise.
   sudo systemctl start nginx
   # Verify the local health file responds successfully and contains ok.
   curl -fsS http://127.0.0.1/healthz
   ```
   Perform the restart even if the diagnostic step fails. The ALB may briefly mark targets unhealthy if this instance is in service.
4. **Verify:** Nginx is active, `/healthz` returns `ok` and the Shop page is rendered. Run `sudo systemctl is-active nginx` after restart; expect `active`. Run `exit` (or close the Console session) before returning to local AWS CLI commands. A healthy instance endpoint does **not** prove an ALB request works; that is Day 7.

**Expected catalogue:** The response from `/` includes `Keyboard - £49`, `Mouse - £25` and `Monitor - £189`. A generic `Shop` heading alone is insufficient to verify the book's actual application content. The `/healthz` endpoint is a plain file containing `ok`.

**Cleanup:** No new resources are created by these checks. Keep the instance for the next lab or terminate only when no ASG depends on it. See [cleanup](../../docs/cleanup.md). Next: [Day 7](../day-07-load-balancing/README.md).
