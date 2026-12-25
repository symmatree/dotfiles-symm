#!/usr/bin/env bash
set -euxo pipefail
cd "$(dirname "$0")"
SAVE_DIR=$(pwd)

export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y \
	--no-install-recommends \
	ansible \
	apt-transport-https ca-certificates \
	apt-utils dialog \
	sudo procps file git openssh-server \
	tree bsdmainutils \
	aspell

EXTRA_VARS=""
if [ -n "${1:-}" ]; then
	EXTRA_VARS="-e @${SAVE_DIR}/vars/${1}.yaml"
fi
# Ansible's sudo has no terminal, so it cannot reuse the apt-get password above; until
# install.sh stows sudoers.d, ask for it.
BECOME_ARGS=""
if ! sudo -n true 2>/dev/null; then
	BECOME_ARGS="--ask-become-pass"
fi
# Ansible's own Python is the system one: an active venv (~/.venv, which the playbook
# creates) lacks Ansible's module dependencies.
# shellcheck disable=SC2086
ansible-playbook -v "$SAVE_DIR/install-tools.ansible.yaml" -i "localhost," --connection=local \
	-e ansible_python_interpreter=/usr/bin/python3 $BECOME_ARGS $EXTRA_VARS

sudo apt-get dist-upgrade -y
sudo apt-get autoremove -y
