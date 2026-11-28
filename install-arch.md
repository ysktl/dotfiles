# ArchLinux dotfiles

## BIOS
- `archinstall`
    - `Mirrors and repositories`
        - 日本のミラーサーバーを指定
    - `Disk configuration`
        - デフォルトのまま
        - パーティションはext4
    - `Hostname`
        - ysktl
    - `Authentication`
        - ルートパスワードを設定
        - ユーザーを追加
    - `Profile`
        - `Type`
            - `Desktop`
                - niri
                    - seatd
        - `Greeter`
            - sddm
    - `Network Configuration`
        - デフォルトで設定

## Install

### chezmoi

1. `sudo pacman -S chezmoi`
2. `sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply ysktl`
3. `chezmoi cd`
4. `chmod 777 ./install.sh`
5. `./install.sh`

### bootloader

1. `paru -S --noconfirm plymouth-theme-mikuboot-git plymouth update-grub`
2. `sudo vim /etc/mkinitcpio.conf`
3. HOOKS の最後に plymouth を追加
  - `HOOKS=(base ... plymouth)`
4. `sudo mkinitcpio -P`
5. `sudo plymouth-set-default-theme -R mikuboot`
6. `sudo vim /etc/default/grub`
7. 以下を追加
  - `GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet splash udev.log-priority=3"`
8. `sudo update-grub`
9. 再起動

### SDDM theme

- [Refer to the Document](https://github.com/ysktl/simple_sddm_2_roman)

