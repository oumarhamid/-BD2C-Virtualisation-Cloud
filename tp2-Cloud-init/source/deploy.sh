#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
IMAGES="/var/lib/libvirt/images"
BASE="$IMAGES/ubuntu-template-v1.qcow2"

if [ "$#" -ne 1 ]; then
    echo "Usage : $0 NOM_VM"
    exit 1
fi

VM="$1"

if [[ ! "$VM" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
    echo "Erreur : nom de VM invalide."
    exit 1
fi

CONFIG="$ROOT/generated/$VM"
ISO="$ROOT/generated/seed-$VM.iso"
DISK="$IMAGES/$VM.qcow2"
SEED="$IMAGES/$VM-seed.iso"

# Verification des VM existantes
DOMAINS=$(sudo virsh --connect qemu:///system list --all --name)

if grep -Fxq "$VM" <<< "$DOMAINS"; then
    echo "Erreur : la VM $VM existe deja."
    exit 1
fi

# Protection des fichiers existants
if sudo test -e "$DISK" || sudo test -e "$SEED"; then
    echo "Erreur : des fichiers disque ou ISO existent deja."
    exit 1
fi

# Verification de l'image de reference
if ! sudo test -f "$BASE"; then
    echo "Erreur : image de reference introuvable."
    exit 1
fi

# Verification des configurations Cloud-Init
for file in user-data meta-data network-config; do
    if [ ! -f "$CONFIG/$file" ]; then
        echo "Erreur : fichier $CONFIG/$file introuvable."
        exit 1
    fi
done

# Creation de l'ISO NoCloud
echo "=== Creation de l'ISO NoCloud ==="

cd "$CONFIG"

genisoimage -output "$ISO" \
    -volid cidata -joliet -rock \
    user-data meta-data network-config

# Preparation du disque et de l'ISO
echo "=== Preparation des disques ==="

sudo cp "$BASE" "$DISK"
sudo cp "$ISO" "$SEED"

# Deploiement de la machine virtuelle
echo "=== Deploiement de $VM ==="

sudo virt-install --connect qemu:///system \
    --name "$VM" --memory 1536 --vcpus 2 \
    --disk path="$DISK",format=qcow2,bus=virtio \
    --disk path="$SEED",device=cdrom \
    --network network=default,model=virtio \
    --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
    --import --os-variant ubuntu24.04 \
    --graphics vnc,listen=127.0.0.1 --noautoconsole

echo "=== Deploiement termine ==="

sudo virsh list --all
