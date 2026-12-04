#!/bin/bash
set -e

configure_node() {
  NODE_NAME=$1
  NEW_IP=$2
  echo "=== Запускаем $NODE_NAME и ждём SSH ==="
  sudo virsh start "$NODE_NAME"
  until timeout 1 bash -c "echo > /dev/tcp/192.168.122.50/22" 2>/dev/null; do sleep 1; done
  sleep 2
  ANSIBLE_HOST_KEY_CHECKING=False ansible -i "192.168.122.50," all -u ansible \
    --private-key=/home/o4irt/.ssh/id_ed25519 \
    -e "ansible_python_interpreter=/usr/bin/python3" -b -m shell \
    -a "hostnamectl set-hostname $NODE_NAME && sed -i 's/192.168.122.50/$NEW_IP/g' /etc/network/interfaces && nohup bash -c 'sleep 1 && reboot' >/dev/null 2>&1 &"
  while timeout 1 bash -c "echo > /dev/tcp/192.168.122.50/22" 2>/dev/null; do sleep 1; done
  echo "=== $NODE_NAME переведён на $NEW_IP ==="
}

configure_node k3s-master    192.168.122.10
configure_node k3s-worker-01 192.168.122.11
configure_node k3s-worker-02 192.168.122.12
configure_node k3s-worker-03 192.168.122.13

sleep 8
ANSIBLE_HOST_KEY_CHECKING=False ansible -i ~/devops-infra/ansible/inventory.ini k3s_cluster -m ping
