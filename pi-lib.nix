{inputs}: {
  mkRpi5 = {
    username ? "pi",
    hostname ? "raspberry",
    addSdImage ? true,
    extraModules ? [],
  }: let
    cfg = inputs.nixos-raspberrypi.lib.nixosSystem {
      modules = with inputs.nixos-raspberrypi.nixosModules;
        [
          {config._module.args = {inherit username hostname;};}
          raspberry-pi-5.base
        ]
        ++ extraModules
        ++ (
          if addSdImage
          then [
            inputs.nixos-raspberrypi.nixosModules.sd-image
            {
              sdImage.compressImage = false;
            }
          ]
          else []
        )
        ++ [
          ({
            pkgs,
            lib,
            ...
          }: {
            options.netboot.enable = lib.mkEnableOption "Boot from internet";
            config = {
              boot.loader.raspberry-pi.bootloader = "kernel";
              boot.kernelParams = [
                # Параметры ядра необходимые для работы k3s
                "cgroup_enable=cpuset"
                "cgroup_memory=1"
                "cgroup_enable=memory"
              ];

              # # Выключаем сжатие для ускорения сборки образа sd-карты
              # boot.initrd.compressor = "cat";
              # system.build = lib.mkIf config.netboot.enable {
              #   squashfsStore = lib.mkForce (pkgs.callPackage (pkgs.path + "/nixos/lib/make-squashfs.nix") {
              #     storeContents = config.netboot.storeContents;
              #     comp = "zstd -Xcompression-level 1"; # или полностью без сжатия ниже:
              #   });
              # };
              # Включаем Flakes и новый CLI
              nix.settings.experimental-features = ["nix-command" "flakes"];

              # Настройка сети и SSH для удалённого управления
              services.openssh = {
                enable = true;
                settings = {
                  PasswordAuthentication = true; # лучше заходить по SSH-ключу но для отладки включим
                  PermitRootLogin = "yes";
                };
              };
              networking.networkmanager.enable = true;
              services.resolved.enable = true;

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
          {
            # Обеспечение откатов (3 пункта ниже убирают интерактивный shell и ставят вместо него перезагрузку)
            # 1. Disable interactive emergency shell (which hangs forever on headless Pis)
            systemd.enableEmergencyMode = false;

            # 2. Configure systemd to use the Raspberry Pi hardware watchdog
            systemd.settings.Manager = {
              RuntimeWatchdogSec = "15s";
              RebootWatchdogSec = "2min";
            };

            # 3. Reboot immediately if emergency.target is ever reached
            systemd.units."emergency.target".overrideStrategy = "asDropin";
            systemd.units."emergency.target".text = ''
              [Unit]
              FailureAction=reboot-force
            '';
          }
        ];
    };
  in {
    flake = {
      nixosConfigurations.${hostname} = cfg;
      images =
        if addSdImage
        then {
          "${hostname}" = cfg.config.system.build.sdImage;
        }
        else {};
      kernel.${hostname} = cfg.config.system.build.kernel;
      initrd.${hostname} = cfg.config.system.build.initialRamdisk;
    };
  };
}
