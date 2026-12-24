# Dotfiles for NixOS+Hyprland for a keyboard-centric development and video editing workflow
[![Test flake builds successfully](https://github.com/Magiclovekorean/dotfiles/actions/workflows/test-flake.yml/badge.svg?event=push)](https://github.com/Magiclovekorean/dotfiles/actions/workflows/test-flake.yml)
[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc/blob/main/LICENSE)


## Table of contents
- [About](#about)
- [Instalation](#installation)
- [Dualbooting with `Windows`](#dualbooting-with-windows)
- [Wallpapers](#Wallpapers)
- [License](#license)

## About
These are the dotfiles I use on NixOS
The dotfiles contain config for Neovim, Hyprland, openrazer, tmux, etc.


## Installation
1. Enter the minimal NixOS ISO
2. Escalate to root with
```bash
sudo -i
```
3. If not using ethernet, connect to network via `nmtui`
4. To locate the disk in which you want to install NixOS, run 
```bash
lsblk
```
5. - If installing `NixOS` alone: Supposing the disk on which I want to install NixOS is `nvme0n1`, partition the disks, I use `cfdisk` to do so.
    , create a 1G `EFI` partition with 
    type `EFI` and 
    leave the remaining space for the `root partition`. 
    
    - If dualbooting with `Windows`: Read [Dualbooting with `Windows`](#dualbooting-with-windows)

6. Format the created partition as follows:
```bash
mkfs.ext4 -L nixos /path/to/root/partition
mkfs.fat -F 32 -n boot /path/to/efi/partition
```
7. Mount the formatted partitions as shown below:
```bash
mount /path/to/root/partition /mnt
mount --mkdir /path/to/efi/partition /mnt/boot
```
8. Move this repo to `/mnt`, I suggest `/mnt/home/magictt/Desktop/repos`
9. Use the `autoSetup.sh` script that does the remaining setup.
```bash
chmod +x autoSetup.sh
./autoSetup.sh
```

### Dualbooting with `Windows`
Assuming you have leaved space for NixOS on the disk:
The process is almost the same to the normal installation.
You have to reuse the `EFI` partition `Windows` created by NOT creating another, NOT formatting it and just mounting it.
So, just create, format and mount the `root` partition.
For more information, visit [`NixOS` wiki](https://wiki.nixos.org/wiki/Dual_Booting_NixOS_and_Windows) and 
                            [`Arch` wiki (because it is very well explained)](https://wiki.archlinux.org/title/Dual_boot_with_Windows).

### Wallpapers
- The wallpapers I have are [Archie Chrisanthou's Digitally Painted Desktop Wallpapers](https://archdrawsalot.gumroad.com/l/arcnar), an everforest wallpaper form pixie-sddm theme, [this wallpaper from wallhaeven](https://wallhaven.cc/w/vgyyxl) and [this solar eclipse one from wallhaven](https://wallhaven.cc/w/48kg82), I have them In ~/Desktop/walls/ move the wallpapers of your choice there and change ~/.config/hypr/hyprpaper.conf to modify the path option.

### Work in progress
- [`add-quickshell`](https://github.com/Magiclovekorean/dotfiles/tree/add-quickshell) is a work in progress branch that adds [Quickshell](https://quickshell.org) as the main bar. The shell it adds is still the one from the [Quickshell introduction guide](https://quickshell.org/docs/v0.3.0/guide/introduction/), so it is not a replacement for the waybar config that `main` uses yet.

## License
This repository is licensed under [`MITNC-1.0`](LICENSE) (MIT + NO CLAUDE), from [the-shop/mitnc](https://github.com/the-shop/mitnc/tree/main). See [`LICENSE`](LICENSE) for the full terms.

