#!/usr/bin/env bash
set -euxo pipefail
image=ghcr.io/blitz-512/osiris-linux
tag=latest

mkdir -p "$(realpath -m /root)" /var/lib/rpm-state
mount -o remount,rw /proc/sys || true

# Copy of the system onto the USB, so installing works offline
podman pull "$image:$tag"

dnf install -y anaconda-live anaconda-webui libblockdev-{btrfs,lvm,dm} \
    dracut-live livesys-scripts grub2-efi-x64-cdboot xorriso isomd5sum

# Initramfs that can boot from the USB
kernel=$(ls /usr/lib/modules | sort -V | tail -1)
DRACUT_NO_XATTR=1 dracut -v --force --zstd --reproducible --no-hostonly \
    --add "dmsquash-live dmsquash-live-autooverlay" \
    "/usr/lib/modules/$kernel/initramfs.img" "$kernel"

# Live user session
sed -i 's/^livesys_session=.*/livesys_session=gnome/' /etc/sysconfig/livesys
systemctl enable livesys.service livesys-late.service

# Installer: name it OSIRIS and pin it to the dock
for f in /usr/share/applications/liveinst.desktop /usr/share/applications/org.fedoraproject.AnacondaInstaller.desktop; do
    [ -f "$f" ] || continue
    sed -i -e '/^Name\[/d' -e '/^NoDisplay=/d' -e '0,/^Name=/s/^Name=.*/Name=Install OSIRIS/' "$f"
    launcher=$(basename "$f")
done
cat > /etc/dconf/db/local.d/99-live <<X
[org/gnome/shell]
favorite-apps=['org.gnome.Ptyxis.desktop','${launcher:?installer launcher not found}','org.gnome.Nautilus.desktop','org.mozilla.firefox.desktop']
X
dconf update

# What gets installed, and where it updates from afterwards
cat >> /usr/share/anaconda/interactive-defaults.ks <<X

ostreecontainer --url=$image:$tag --transport=containers-storage --no-signature-verification

%post --erroronfail
sed -i 's|container-image-reference=.*|container-image-reference=ostree-image-signed:docker://$image:$tag|' /ostree/deploy/default/deploy/*.origin
%end
X

# Boot files that the ISO builder expects
mkdir -p /boot/efi
cp -av /usr/lib/efi/*/*/EFI /boot/efi/
cp -v /boot/efi/EFI/fedora/grubx64.efi /boot/efi/EFI/BOOT/fbx64.efi
mkdir -p /usr/lib/bootc-image-builder
cp /src/iso.yaml /usr/lib/bootc-image-builder/iso.yaml

rm -f /etc/localtime
systemd-firstboot --timezone UTC

# The installer needs more temporary space than a live system normally has
cat > /etc/systemd/system/var-tmp.mount <<'X'
[Unit]
Description=Larger tmpfs for /var/tmp on live system

[Mount]
What=tmpfs
Where=/var/tmp
Type=tmpfs
Options=size=50%%,nr_inodes=1m

[Install]
WantedBy=local-fs.target
X
mkdir -p /var/tmp
systemctl enable var-tmp.mount
dnf clean all
