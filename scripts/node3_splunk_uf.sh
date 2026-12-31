#!/bin/bash
set -e

apt-get update -y && apt-get install -y wget python3

# Download and install Splunk Universal Forwarder 9.3.2
wget -O /tmp/splunkuf.deb "https://splunk.com"
dpkg -i /tmp/splunkuf.deb

cat <<EOF > /opt/splunkforwarder/etc/system/local/user-seed.conf
[user_info]
USERNAME = admin
PASSWORD = ${admin_password}
EOF

# Point UF to Node 1 Private IP on 9997
cat <<EOF > /opt/splunkforwarder/etc/system/local/outputs.conf
[tcpout]
defaultGroup = splunk_core

[tcpout:splunk_core]
server = ${node1_private_ip}:9997
EOF

# Monitor generated logs per student index (student01 - student20)
mkdir -p /var/log/splunk_lab
cat <<EOF > /opt/splunkforwarder/etc/system/local/inputs.conf
EOF

for i in $(seq -w 1 20); do
  mkdir -p "/var/log/splunk_lab/student$i"
  cat <<EOF >> /opt/splunkforwarder/etc/system/local/inputs.conf
[monitor:///var/log/splunk_lab/student$i/access.log]
index = student$i
sourcetype = access_combined

[monitor:///var/log/splunk_lab/student$i/secure.log]
index = student$i
sourcetype = linux_secure

[monitor:///var/log/splunk_lab/student$i/app.json]
index = student$i
sourcetype = _json

[monitor:///var/log/splunk_lab/student$i/syslog.log]
index = student$i
sourcetype = syslog
EOF
done

chown -R splunkfwd:splunkfwd /opt/splunkforwarder /var/log/splunk_lab
/opt/splunkforwarder/bin/splunk start --accept-license --answer-yes --no-prompt
/opt/splunkforwarder/bin/splunk enable boot-start -user splunkfwd

# Create continuous log generator script
cat <<'EOF' > /usr/local/bin/generate_logs.py
import time, random, json
from datetime import datetime

paths = ["/login", "/api/v1/checkout", "/dashboard", "/admin", "/products"]
users = ["alice", "bob", "charlie", "david", "eve"]

while True:
    now = datetime.utcnow()
    apache_ts = now.strftime("%d/%b/%Y:%H:%M:%S +0000")
    sys_ts = now.strftime("%b %d %H:%M:%S")
    iso_ts = now.isoformat() + "Z"

    for i in range(1, 21):
        base = f"/var/log/splunk_lab/student{i:02d}"
        ip = f"192.168.{random.randint(1,254)}.{random.randint(1,254)}"
        status = random.choice([200, 200, 200, 401, 404, 500])
        path = random.choice(paths)
        user = random.choice(users)

        with open(f"{base}/access.log", "a") as f:
            f.write(f'{ip} - {user} [{apache_ts}] "GET {path} HTTP/1.1" {status} {random.randint(200,5000)}\n')

        with open(f"{base}/secure.log", "a") as f:
            f.write(f'{sys_ts} web-srv-01 sshd[1234]: Failed password for invalid user {user} from {ip} port {random.randint(1024,65535)} ssh2\n')

        with open(f"{base}/app.json", "a") as f:
            f.write(json.dumps({"timestamp": iso_ts, "student": f"student{i:02d}", "user": user, "src_ip": ip, "endpoint": path, "status": status}) + "\n")

        with open(f"{base}/syslog.log", "a") as f:
            f.write(f'{sys_ts} fw-edge-01 kernel: [UFW BLOCK] IN=eth0 OUT= SRC={ip} DST=10.0.1.10 PROTO=TCP DPT={random.choice([22,80,443,3389])}\n')

    time.sleep(5)
EOF

# Run log generator as systemd service
cat <<EOF > /etc/systemd/system/splunk-loggen.service
[Unit]
Description=Splunk Training Lab Log Generator
After=network.target

[Service]
ExecStart=/usr/bin/python3 /usr/local/bin/generate_logs.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now splunk-loggen.service

