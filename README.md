# pocket-programming

Ever wished you could code away from home? Now you can—follow the instructions below to turn your Windows 10/11 desktop into an always-on, Linux-based development server. SSH or Mosh in via the Termius app on your phone, and whip out your Bluetooth keyboard for an on-the-go programming experience. For a detailed writeup, gotchas, and further notes, click [here]((https://autumnchiu.com/projects/pocket-programming/).

## tech used

- **Host**: A [Windows 10/11](https://www.microsoft.com/en-us/windows) computer connected to the Internet that you don't mind leaving on 24/7. I built my configuration on Windows 10, but in theory 11 should work too.
- **Linux Environment** Uses [WSL2](https://learn.microsoft.com/en-us/windows/wsl/install), a handy Windows tool that spins up a near-native [Linux](https://www.linux.org/) environment of your choice. Faster than a VM, easier to use than dual-booting—it's the best of all worlds. This README assumes [Ubuntu](https://ubuntu.com/), but you can use your distro of choice.
- **Networking**: [Tailscale](https://tailscale.com/) installed on both WSL2/Ubuntu and your phone/tablet/other mobile device. Creates a "local" area network accessible from anywhere on the Internet (completely safe, I promise!).
- **Terminal**: [Tmux](https://tmux.app/) terminal multiplexer. Multiple windows, resilience against disconnects, consistent sessions between devices—all essential for developers on the move.
- **Editor**: I use [emacs](https://www.gnu.org/software/emacs/) for all my development work; if you rely on IDEs, consider this your sign from above to give emacs or ([vim](https://www.vim.org/)) a try!

#### repo structure
* `setup-windows.ps1` — Windows host bootstrap script (WSL2 update, `.wslconfig`, AC powercfg rules, and `WSL2-KeepAlive` task).
* `setup-ubuntu.sh` — Ubuntu bootstrap script (locales, core packages, `systemd` services, and dynamic dotfile symlinks via `REPO_ROOT`).
* `tmux.conf` — `tmux` configuration symlinked to `~/.tmux.conf`.
* `init.el` — Terminal Emacs configuration symlinked to `~/.emacs.d/init.el`.

#### setup on a new machine

1. **Configure BIOS & Windows Power Settings (Manual):**
   * Enable AC power-loss auto-boot in the motherboard BIOS/UEFI so the host recovers automatically after a power outage.
   * Set Windows AC sleep/standby timeouts to **Never** in Windows Power & Sleep settings.
   * *(Optional desktop convenience)* In legacy Windows Console Host (`conhost.exe`) **Properties**, enable **QuickEdit Mode** and **Use Ctrl+Shift+C/V as Copy/Paste**.

2. **Run `setup-windows.ps1` (Admin PowerShell):**
   ```powershell
   .\setup-windows.ps1
   ```
   * Updates WSL2 (`wsl --update`) and sets `Ubuntu-24.04` as the default distro.
   * Writes `%USERPROFILE%\.wslconfig` with VM resource caps plus `vmIdleTimeout=-1` and `instanceIdleTimeout=-1`.
   * Disables Windows AC standby and unattended sleep timeouts via `powercfg`.
   * Registers the `WSL2-KeepAlive` Scheduled Task (`LogonType S4U` at `AtLogOn`, running `wsl.exe -d Ubuntu-24.04 -u root -- sleep infinity`) so Ubuntu boots silently at sign-in without an open console window.

3. **Enable `systemd` & Hostname in `/etc/wsl.conf` (Manual):**
   * Inside Ubuntu, add `[boot] systemd=true` and `[network] hostname=minibox` to `/etc/wsl.conf`.
   * From Windows PowerShell/Command Prompt, run `wsl --shutdown` so WSL2 restarts with `systemd` active and the `minibox` hostname applied.

4. **Clone the Repo & Run `setup-ubuntu.sh`:**
   ```bash
   git clone [https://github.com/jjayeon/pocket-programming.git](https://github.com/jjayeon/pocket-programming.git) ~/pocket-programming
   cd ~/pocket-programming
   ./setup-ubuntu.sh
   ```
   * Configures `en_US.UTF-8` locales and updates `apt` package lists.
   * Installs `tailscale`, `openssh-server`, `mosh`, `tmux`, `emacs-nox`, `git`, and Node.js 22 LTS + `npm`.
   * Enables and starts `ssh` and `tailscaled` under `systemd`.
   * Symlinks `init.el` to `~/.emacs.d/init.el` and `tmux.conf` to `~/.tmux.conf` dynamically using `REPO_ROOT`.

5. **Authenticate Tailscale & GitHub SSH (One-Time Interactive):**
   * Join your Tailnet:
     ```bash
     sudo tailscale up
     ```
   * Generate an Ed25519 key (`ssh-keygen -t ed25519`), add `~/.ssh/id_ed25519.pub` to your GitHub account, and verify with `ssh -T git@github.com`.

6. **Connect From iOS (Termius):**
   * Sign into the **Tailscale** iOS app and verify `minibox` appears on your Tailnet.
   * Create a host in **Termius** targeting `minibox` over **Mosh** (or SSH). Logging in automatically attaches to the persistent `main` `tmux` session.
