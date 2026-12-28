# OSIRIS Linux

**The Open Source, Immutable, Resilient & Integrated System you can count on.**

![OSIRIS logo](files/system/usr/share/pixmaps/osiris-logo.png)

OSIRIS is a desktop Linux distribution built on Fedora Atomic (Silverblue) with [BlueBuild](https://blue-build.org). It aims to be a clean, consistent system that works without tinkering.

> OSIRIS is in early development. Expect bugs, and don't rely on it for important data yet.

## What to expect:

- GNOME in dark mode, with window buttons on the left
- A bottom dock, with **Deck** as the app drawer
- OSIRIS logo, wallpaper, top bar mark and boot screen
- Plus Jakarta Sans font, MoreWaita icons and OSIRIS cursors
- Firefox and Loupe as Flatpaks, installed after first boot (needs internet)

## >> Install

### From an ISO:

1. Run **Build OSIRIS ISO** in [Actions](../../actions) and download the result. You need to be signed in to GitHub.
2. Write it to a USB drive.
3. Boot from the drive and follow the installer. It currently has Fedora branding.

Installing can erase your drive, so back up first.

### In a virtual machine:

Forks and maintainers can run **Build OSIRIS VM disk** to get a preinstalled `.vmdk`. It needs a repository secret named `VM_PASSWORD`. Create a VM with EFI enabled, attach the disk and log in as `osiris`. Use it for testing only.

### From another Fedora Atomic system:

```bash
sudo bootc switch ghcr.io/blitz-512/osiris-linux:latest
sudo systemctl reboot
```

## Update and roll back:

```bash
sudo bootc upgrade     # get the latest image, then reboot
sudo bootc rollback    # return to the previous one, then reboot
```

## Planned:

- Security and privacy hardening
- No built-in AI features
- OSIRIS-branded installer

## License:

The project's own code is under the [Apache 2.0 License](LICENSE). Fedora is a trademark of Red Hat; OSIRIS is not affiliated with or endorsed by the Fedora Project.
