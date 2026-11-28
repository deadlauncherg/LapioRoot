# LapioPlays-FreeRoot

A portable Debian/Ubuntu userspace launcher for Linux, powered by PRoot. It is not tied to Render or any single hosting provider.

## Quick start (Linux)

```bash
git clone https://github.com/YOUR_USERNAME/LapioPlays-FreeRoot.git
cd LapioPlays-FreeRoot
bash install.sh
```

Choose Debian 12, Ubuntu 22.04 or Ubuntu 24.04. Inside the guest, use `apt update`, `apt install`, Git and ordinary userspace tools. Run `exit` to leave the guest; run `bash root.sh` again to reopen it.

## Where it works

- Linux VPS and dedicated servers (x86_64 and ARM64)
- Linux desktop distributions, provided PRoot and the required host tools can run
- Docker/Podman or other OCI containers when the container permits PRoot and has enough storage
- Windows through WSL2 with a supported Linux distribution

It is not a native Windows or macOS installer. On macOS, use a Linux VM/container. Some restricted hosting platforms block PRoot, required syscalls, outbound downloads, interactive shells or persistent storage; those platforms cannot be guaranteed to work.

## Optional container use

Build with `docker build -t lapioplays-freeroot .` and run with persistent storage:

```bash
docker run -it --rm -v lapioplays-data:/data lapioplays-freeroot bash
```

Then run `bash /opt/lapioplays/root.sh`. The same image can be used with compatible Docker/Podman hosts; no provider-specific configuration is included.

## Storage and customization

The guest root filesystem is stored in `${LAPIOPLAYS_HOME:-$HOME/.lapioplays}`. Set `LAPIOPLAYS_HOME` to a persistent location before launching to change it.

## Limitations

PRoot presents UID 0 inside the guest so `apt` can install packages into that guest filesystem. It does **not** grant real host root or kernel privileges. Host mounts, kernel modules, host firewall changes, privileged networking and systemd services are not provided. PRoot is not a security boundary; do not use it to isolate untrusted code.

Root filesystems are downloaded from Linux Containers image mirrors and PRoot may be downloaded from its upstream static binary service. Network access and sufficient disk space are required. Supported CPU architectures are x86_64 and ARM64.

## Branding

The guest prompt is `root@lapioplays` and LapioPlays completion messages are enabled in the interactive Bash shell.

## Credits

Independent project by LapioPlays, inspired by the simple workflow of Foxytouxxx FreeRoot. PRoot and Linux root filesystem images remain the property of their respective upstream projects.
