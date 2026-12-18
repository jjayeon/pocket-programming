# pocket-programming

Ever wished you could code away from home? Now you can—follow the instructions below to turn your Windows 10/11 desktop into an always-on, Linux-based development server. SSH or Mosh in via the Termius app on your phone, and whip out your Bluetooth keyboard for an on-the-go programming experience. For a detailed writeup, gotchas, and further notes, click [here](https://autumnchiu.com/projects/pocket-programming/).

## tech used

- **Host**: A [Windows 10/11](https://www.microsoft.com/en-us/windows) computer connected to the Internet that you don't mind leaving on 24/7. I built my configuration on Windows 10, but in theory, 11 should work too.
- **Linux Environment** Uses [WSL2](https://learn.microsoft.com/en-us/windows/wsl/install), a handy Windows tool that spins up a near-native [Linux](https://www.linux.org/) environment of your choice. Faster than a VM, easier to use than dual-booting—it's the best of all worlds. This README assumes [Ubuntu](https://ubuntu.com/), but you can use your distro of choice.
- **Networking**: [Tailscale](https://tailscale.com/) installed on both WSL2/Ubuntu and your phone/tablet/other mobile device. Creates a "local" area network accessible from anywhere on the Internet (completely safe, I promise!).
- **Terminal**:
    - [Tmux](https://tmux.app/) terminal multiplexer. Multiple windows, resilience against disconnects, consistent sessions between devices—all essential for developers on the move.
    - [Termius](https://termius.com/) to get a live terminal connected to your Linux system. Install on your phone or tablet.
- **Editor**: I use [emacs](https://www.gnu.org/software/emacs/) for all my development work; if you rely on IDEs, consider this your sign from above to give emacs or ([vim](https://www.vim.org/)) a try!

## file guide

- `setup-windows.psl`: Setup file for Windows settings. Internet scripts are scary, so here's a brief summary of what it does:
    - Updates `wsl.exe`
    - Verifies that your target distro is available (installing if needed)
    - Inspects your system to set sensible maximums for RAM, processors, and swap space
    - Disables sleep on idle (including at your lock screen!)
    - Writes a `.wslconfig` file telling WSL not to time out and to use the above sensible maximums
    - Writes an `/etc/wsl.conf` file on your Linux system specifying its network name and to use `systemd` as PID 1
    - Restarts `wsl.exe` to apply the above settings files
    - Sets `wsl.exe` to run on startup (and stay awake indefinitely) and runs it immediately
    - Pretty-prints status updates through the entire process, so you can see what's going on
 - `setup-ubuntu.sh`: Setup file for Ubuntu (or other Linux distro). Once again, an action-by-action explanation for your peace of mind:
    - Installs prerequisite packages (OpenSSH, Mosh, tmux, locales, curl, ca-certificates, gnupg)
    - Sets a UTF-8 locale to avoid an obscure bug
    - Enables and restarts ssh
    - Creates `.ssh/authorized_keys` and ensures appropriate permissions
    - Symlinks the dotfiles `tmux.conf` and `init.el` (explained below)
    - Installs Tailscale via GPG keyring
    - Enables and starts `tailscaled`
    - Pretty-prints status updates the whole time
    - Prints final setup instructions
- `tmux.conf`: Config file for tmux. Among other things, enables mouse mode and a long history limit, assigns keyboard shortcuts to windows (Alt+<1-5>), and tunes the status bar for a small phone screen.
- `init.el`: Config file for emacs. Among other things, disables the startup screen, disables the menu bar, enables line numbers, and adds a new keybind for `'set-mark-command` (C-c m) in case C-Spc doesn't work. Safe to ignore if you don't use emacs.

## SETUP INSTRUCTIONS

1. **Configure BIOS & Windows Power Settings (Manual):**
    - (optional) [Load into your motherboard BIOS/UEFI](https://www.hp.com/us-en/tech-takes/software/how-to/how-to-enter-bios-setup-windows-pcs.html) to enable auto-recovery after a power outage. (If you don't know what BIOS/UEFI means, skip this step.)
    - Go to Windows Settings -> System -> Power and disable sleep mode on idle.
    - Edit `setup-windows.psl` to include your desired distro and Linux host name. (set to Ubuntu and "minibox" by default).
  
2. **Run `setup-windows.ps1` (Admin PowerShell):**
    - In Windows PowerShell, run:
   ```powershell
   .\setup-windows.ps1
   ```

3. **Run `setup-ubuntu.sh` (Ubuntu):**
    - In Ubuntu, run:
   ```bash
   ./setup-ubuntu.sh
   ```
   - Follow the on-screen instructions to finish setting up Tailscale.

4. **Launch Tailscale & Set Up GitHub SSH (One-Time Interactive):**
   - Join your Tailnet:
     ```bash
     sudo tailscale up
     ```
   - Generate an Ed25519 key (`ssh-keygen -t ed25519`), add `~/.ssh/id_ed25519.pub` to your GitHub account, and verify with `ssh -T git@github.com`.

5. **Connect From iOS (Termius):**
    - Install Tailscale and Termius on your phone.
    - Sign into the **Tailscale** app, connect to your Tailnet, and confirm that your Linux machine appears.
    - Create a host in **Termius** targeting your Linux machine over **Mosh** (or SSH). Logging in automatically attaches to the persistent `main` `tmux` session.
    - Type some commands to make sure everything works!
