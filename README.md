# LapioPlays-FreeRoot

A small interactive Debian/Ubuntu userspace installer powered by PRoot.

## Run

```bash
git clone https://github.com/YOUR_USERNAME/LapioPlays-FreeRoot.git
cd LapioPlays-FreeRoot
bash root.sh
```

Choose Debian 12, Ubuntu 22.04 or Ubuntu 24.04. Inside the environment, `apt update`, `apt install`, Git, and normal userspace commands work. Type `exit` to return to the host shell.

## Render

This repository includes a Render Background Worker blueprint and a Dockerfile. Deploy it as a **Background Worker**, then open the service's Shell and run:

```bash
cd /opt/lapioplays
bash root.sh
```

The blueprint attaches a 10 GB persistent disk at `/data`, so the Linux rootfs is stored under `/data/lapioplays`. Adjust `sizeGB` in `render.yaml` if needed. A paid Render worker and Shell access may be required; a Render web service URL does not automatically provide an interactive terminal.

## Notes

- Supports Linux `x86_64` and `aarch64` hosts.
- PRoot presents UID 0 inside the guest so package managers such as `apt` can install packages in the guest filesystem.
- This is **not real host root**. Kernel-level operations, mounting real filesystems, loading modules, host firewall changes, and systemd are not provided by PRoot.
- Keep the persistent disk attached. Without persistent storage, downloaded packages and changes can be lost when the instance is replaced.
- Root filesystem archives are downloaded from Linux Containers image mirrors. Network access is required during installation.
- PRoot is a userspace compatibility layer, not a security boundary. Do not run untrusted code in it.

## Credits

LapioPlays-FreeRoot is an independent project inspired by the simple interactive workflow of [Foxytouxxx FreeRoot](https://github.com/foxytouxxx/freeroot). PRoot and Linux root filesystem images are provided by their respective upstream projects. See their licenses and notices before redistributing upstream binaries or images.
