MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="==MYBOUNDARY=="

--==MYBOUNDARY==
Content-Type: text/x-shellscript; charset="us-ascii"

#!/bin/bash
set -e

# Pre-bootstrap hardening
LOGFILE=/var/log/pre-bootstrap-setup.log
echo "Starting pre-bootstrap hardening..." | tee -a $LOGFILE

dnf -y update | tee -a $LOGFILE
dnf -y install net-tools curl-minimal vim-enhanced bind-utils procps-ng tcpdump | tee -a $LOGFILE

# Configure SELinux (but don't enforce yet to allow bootstrap)
sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config | tee -a $LOGFILE
echo "SELinux configured for enforcing mode (will be enforced post-bootstrap)" | tee -a $LOGFILE

echo "Pre-bootstrap hardening complete" | tee -a $LOGFILE

--==MYBOUNDARY==
Content-Type: text/x-shellscript; charset="us-ascii"

#!/bin/bash
# Post-bootstrap hardening
LOGFILE=/var/log/post-bootstrap-setup.log
echo "Starting post-bootstrap hardening..." | tee -a $LOGFILE

# Now enforce SELinux after bootstrap is complete
# First fix SELinux contexts for all Kubernetes and container runtime binaries
restorecon -R /usr/bin/nodeadm* 2>&1 | tee -a $LOGFILE || echo "nodeadm context restore failed (may not exist)" | tee -a $LOGFILE
restorecon -R /usr/bin/kubelet 2>&1 | tee -a $LOGFILE || echo "kubelet context restore failed (may not exist)" | tee -a $LOGFILE
restorecon -R /usr/bin/containerd* 2>&1 | tee -a $LOGFILE || echo "containerd context restore failed (may not exist)" | tee -a $LOGFILE
restorecon -R /usr/bin/runc 2>&1 | tee -a $LOGFILE || echo "runc context restore failed (may not exist)" | tee -a $LOGFILE
restorecon -R /usr/bin/ctr 2>&1 | tee -a $LOGFILE || echo "ctr context restore failed (may not exist)" | tee -a $LOGFILE
restorecon -R /etc/kubernetes 2>&1 | tee -a $LOGFILE || echo "kubernetes config context restore failed" | tee -a $LOGFILE
restorecon -R /etc/containerd 2>&1 | tee -a $LOGFILE || echo "containerd config context restore failed" | tee -a $LOGFILE
restorecon -R /usr/bin/amazon-ssm-agent 2>&1 | tee -a $LOGFILE || echo "ssm_agent config context restore failed" | tee -a $LOGFILE
setenforce 1 2>&1 | tee -a $LOGFILE
echo "SELinux status: $(getenforce)" | tee -a $LOGFILE

# Disable SSH
systemctl stop sshd | tee -a $LOGFILE
systemctl disable sshd | tee -a $LOGFILE
systemctl mask sshd | tee -a $LOGFILE

echo "Post-bootstrap hardening complete" | tee -a $LOGFILE

--==MYBOUNDARY==--
