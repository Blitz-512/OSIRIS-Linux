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
favorite-apps=['org.gnome.Ptyxis.desktop','org.gnome.Nautilus.desktop','org.mozilla.firefox.desktop','org.gnome.Settings.desktop','${launcher:?installer launcher not found}']
X
dconf update

# What gets installed, and where it updates from afterwards
cat >> /usr/share/anaconda/interactive-defaults.ks <<X

ostreecontainer --url=$image:$tag --transport=containers-storage --no-signature-verification

%post --erroronfail
# (kept in the same %post)
sed -i 's|container-image-reference=.*|container-image-reference=ostree-image-signed:docker://$image:$tag|' /ostree/deploy/default/deploy/*.origin
%end

# Keep the Wi-Fi networks joined in the live session
%post --nochroot
mkdir -p /mnt/sysroot/etc/NetworkManager/system-connections
cp -a /etc/NetworkManager/system-connections/. /mnt/sysroot/etc/NetworkManager/system-connections/
%end
X

# Ask for everything during setup: language, Wi-Fi, time zone, disk and user
cat > /etc/anaconda/conf.d/99-osiris.conf <<'X'
[User Interface]
hidden_webui_pages =
hidden_spokes =
X

# OSIRIS logo and colour in the installer
for d in /usr/share/cockpit/branding/fedora /usr/share/cockpit/branding/fedora-silverblue; do
    mkdir -p "$d"
    cp /usr/share/pixmaps/osiris-logo.png "$d/osiris-logo.png"
    cat >> "$d/branding.css" <<'X'

.logo { background-image: url("osiris-logo.png") !important; background-size: contain; }
:root {
    --pf-t--global--color--brand--default: #3900f4;
    --pf-t--global--color--brand--hover: #5a2bff;
}
X
done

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
