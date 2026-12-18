{
  config.flake.modules.nixos.kube-master = {
    config,
    pkgs,
    lib,
    ...
  }: {
    services.dnsmasq.settings = {
      # Включаем встроенный TFTP-сервер
      enable-tftp = true;
      tftp-root = "/srv/tftp";
    };
    networking.firewall.allowedUDPPorts = [
      69 # tftp server
    ];

    # Привязываем tftp папку к nvme диску
    fileSystems."/srv/tftp" = {
      device = "/mnt/nvme/tftp"; # Исходная директория
      fsType = "none";
      options = ["bind"];
      depends = ["/mnt/nvme"];
    };

    # Создаем systemd сервис, который будет помещать данные о загрузке в /srv/tftp
    systemd.services.copy-boot-data = let
      slave-cfg = config.kube-master.netboot-slave-configuration.config;
      cmdlineTxt = pkgs.writeText "cmdline.txt" (
        lib.concatStringsSep " " (
          ["init=${slave-cfg.system.build.toplevel}/init"]
          ++ slave-cfg.boot.kernelParams
        )
      );
    in {
      description = "Copies slave boot data to tftp folder /srv/tftp";
      after = ["srv-tftp.mount"];
      requires = ["srv-tftp.mount"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      path = with pkgs; [gawk gnugrep gzip];
      script = ''
        # Конфиг, который rpi воркер будет использовать для загрузки
        cat <<EOF > /srv/tftp/config.txt
        arm_64bit=1
        kernel=Image.gz
        initramfs initrd followkernel
        device_tree=bcm2712-rpi-5-b.dtb
        EOF
        # Команда запука читается из cmdline.txt
        cat ${cmdlineTxt} > /srv/tftp/cmdline.txt

        # Копируем ядро и сжимаем его
        cp ${slave-cfg.system.build.kernel}/Image /srv/tftp/
        gzip -f /srv/tftp/Image

        # Копируем dtb файл и overlays(типа драйверы для подключаемых модулей)
        cp ${slave-cfg.system.build.kernel}/dtbs/broadcom/bcm2712-rpi-5-b.dtb /srv/tftp/
        cp -r ${slave-cfg.system.build.kernel}/dtbs/overlays/ /srv/tftp/

        # Копируем initrd
        cp ${slave-cfg.system.build.netbootRamdisk}/initrd /srv/tftp/
      '';
    };

    # prevent nix-collect-garbage from deleting the worker closure
    system.extraSystemBuilderCmds = ''
      ln -s ${config.kube-master.netboot-slave-configuration.config.system.build.toplevel} $out/worker-closure
    '';
  };
}
