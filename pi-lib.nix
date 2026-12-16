{inputs}: {
  mkRpi5 = {
    username ? "pi",
    hostname ? "raspberry",
    extraModules ? [],
  }: let
    cfg = inputs.nixos-raspberrypi.lib.nixosSystem {
      modules = with inputs.nixos-raspberrypi.nixosModules;
        [
          {config._module.args = {inherit username hostname;};}
          raspberry-pi-5.base
          sd-image
        ]
        ++ extraModules
        ++ [
          ({pkgs, ...}: {
            config = {
              boot.loader.raspberry-pi.bootloader = "kernel";
              boot.kernelParams = [ # Параметры ядра необходимые для работы k3s
                "cgroup_enable=cpuset"
                "cgroup_memory=1"
                "cgroup_enable=memory"
              ];

              # Включаем Flakes и новый CLI
              nix.settings.experimental-features = ["nix-command" "flakes"];

              # Настройка сети и SSH для удалённого управления
              services.openssh = {
                enable = true;
                settings = {
                  PasswordAuthentication = false; # лучше заходить по SSH-ключу
                  PermitRootLogin = "no";
                };
              };
              networking.networkmanager.enable = true;

              sdImage.compressImage = false;

              # Основной пользователь
              users.users.${username} = {
                isNormalUser = true;
                extraGroups = ["wheel" "networkmanager"];
                openssh.authorizedKeys.keys = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICx5NtGFqXj14jHKzORv2h7ugdDocSwOc7QaznKSDnn9 tias@laptop-tias"]; # Мой публичный ssh ключ
                initialHashedPassword = "$6$QnO.qxlgQ6te0gd2$yMVE8G83vQ7m5fv9roswV3Z7i2x5eHz3SFXjX1QItgLHqrlMvURKHe89jiKCZ.pArdZXq77LRCEyIsZ0QhC0l."; # Хеш моего пароля
              };
              nix.settings.trusted-users = ["root" "@wheel"];
              security.sudo.wheelNeedsPassword = false;

              # Полезные базовые утилиты
              environment.systemPackages = with pkgs; [
                git
                vim
                btop
              ];

              # Не меняйте после первой установки
              system.stateVersion = "26.05";
            };
          })
        ];
    };
    start-script = pkgs:
      pkgs.writeShellScriptBin "run-nixos-vm" ''
        bindPort=$1
        fwd=""
        if [[ ! -z "$bindPort" ]]; then
          fwd=",hostfwd=tcp::$bindPort-:22"
        fi
        img=$(echo ${cfg.config.system.build.sdImage}/sd-image/*.img)
        cp "$img" /tmp/${hostname}.img
        chmod u+rw /tmp/${hostname}.img
        ${pkgs.qemu}/bin/qemu-system-aarch64 \
          --machine virt \
          -cpu cortex-a76 -smp 4 -m 4G \
          -drive file=/tmp/${hostname}.img,format=raw,if=none,id=hd0 \
          -device virtio-blk-device,drive=hd0 \
          -nographic \
          -netdev user,id=net0"$fwd" \
          -device virtio-net-pci,netdev=net0 \
          -initrd ${cfg.config.system.build.initialRamdisk}/initrd \
          -kernel ${cfg.config.system.build.kernel}/Image \
          -append "earlycon=pl011,0x09000000 loglevel=8 console=ttyAMA0,115200 rootwait init=${cfg.config.system.build.toplevel}/init"
      '';
  in {
    flake = {
      nixosConfigurations.${hostname} = cfg;
      images.${hostname} = cfg.config.system.build.sdImage;
      kernel.${hostname} = cfg.config.system.build.kernel;
      initrd.${hostname} = cfg.config.system.build.initialRamdisk;
    };
    perSystem = {pkgs, ...}: {
      packages."run-${hostname}" = start-script pkgs;
    };
  };
}
