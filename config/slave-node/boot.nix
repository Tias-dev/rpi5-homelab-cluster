{meta, ...}: {
  config.flake.modules.nixos.kube-slave = {
    lib,
    config,
    ...
  }: {
    config = {
      # Подключаем сетевую загрузку
      boot.supportedFilesystems = ["nfs"];
      # Include Pi 5 Gigabit Ethernet (macb) and NFS modules in stage-1
      boot.initrd.availableKernelModules = [
        "macb"
        "phylink"
        "broadcom"
        "bcm_phy_lib"
        "nfs"
        "nfsv4"
      ];
      boot.initrd.kernelModules = ["macb" "nfs" "nfsv4"];
      boot.initrd.compressor = "zstd";
      # Сохраняем в сетевом загрузчике только минимально необходимый набор драйверов(иначе будет размер в 720 МБ, который не выходит передать по сети)
      system.build.netbootRamdisk = lib.mkForce config.system.build.initialRamdisk;
      # Bring up DHCP in stage-1 initrd before mounting NFS
      boot.initrd = {
        network = {
          enable = true;
          ssh = {
            enable = true;
            port = 2222; # Меняем порт, чтобы не было конфликтов при подключении по ssh к уже загруженной тачке
            hostKeys = ["/etc/secrets/initrd/ssh_host_ed25519_key"]; # Будет скопирован на тачку, для обратной синхронизации
            authorizedKeys = meta.ssh-keys;
          };
        };
        secrets = {
          "/etc/secrets/initrd/ssh_host_ed25519_key" = lib.mkForce ../../secrets/slave-initrd-ssh-key;
        };
        systemd.network = {
          enable = true;
          networks."10-eth" = {
            matchConfig.Type = "ether";
            networkConfig.DHCP = "yes";
            linkConfig.RequiredForOnline = "routable";
          };
        };
      };

      # Ephemeral tmpfs root (clean state on every reboot)
      fileSystems."/" = {
        device = "none";
        fsType = "tmpfs";
        options = ["defaults" "size=2G" "mode=755"];
      };

      # Shared read-only /nix/store served from master-host
      fileSystems."/nix/store" = {
        device = "${config.master-node-address}:/srv/nfs/nix-store";
        fsType = "nfs";
        options = [
          "vers=4.2"
          "ro"
          "nolock"
          "noatime"
          "rsize=1048576"
          "wsize=1048576"
        ];
        neededForBoot = true;
      };
    };
  };
}
