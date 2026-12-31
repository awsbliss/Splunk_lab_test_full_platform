#!/bin/bash
set -e

apt-get update -y && apt-get install -y wget curl

# Download and install Splunk Enterprise 9.3.2
wget -O /tmp/splunk.deb "https://splunk.com"
dpkg -i /tmp/splunk.deb

# Set initial admin credentials
cat <<EOF > /opt/splunk/etc/system/local/user-seed.conf
[user_info]
USERNAME = admin
PASSWORD = ${admin_password}
EOF

# Enable receiving on port 9997
mkdir -p /opt/splunk/etc/system/local
cat <<EOF > /opt/splunk/etc/system/local/inputs.conf
[splunktcp://9997]
disabled = 0
EOF

chown -R splunk:splunk /opt/splunk
/opt/splunk/bin/splunk start --accept-license --answer-yes --no-prompt
/opt/splunk/bin/splunk enable boot-start -user splunk

# Create 20 isolated indexes, RBAC roles, and users (student01 - student20)
for i in $(seq -w 1 20); do
  IDX="student$i"
  ROLE="role_student$i"
  USER="student$i"

  /opt/splunk/bin/splunk add index "$IDX" -auth "admin:${admin_password}"

  # Configure isolated role in authorize.conf
  cat <<EOF >> /opt/splunk/etc/system/local/authorize.conf

[$ROLE]
importRoles = user
srchIndexesAllowed = $IDX
srchIndexesDefault = $IDX
EOF

  # Create user bound strictly to their isolated role
  /opt/splunk/bin/splunk add user "$USER" -password "${student_password}" -role "$ROLE" -auth "admin:${admin_password}"
done

/opt/splunk/bin/splunk restart

