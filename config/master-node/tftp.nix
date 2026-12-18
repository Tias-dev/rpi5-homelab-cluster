{
  config.flake.modules.nixos.kube-master = {
    config,
    pkgs,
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
      slave-build = config.kube-master.netboot-slave-configuration.config.system.build;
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
        cat ${slave-build.netbootIpxeScript}/netboot.ipxe | grep 'init=' | awk '{ $1=$2=""; NF--; sub(/^ +/,""); print }' > /srv/tftp/cmdline.txt

        # Копируем ядро и сжимаем его
        cp ${slave-build.kernel}/Image /srv/tftp/
        gzip /srv/tftp/Image

        # Копируем dtb файл и overlays(типа драйверы для подключаемых модулей)
        cp ${slave-build.kernel}/dtbs/broadcom/bcm2712-rpi-5-b.dtb /srv/tftp/
        cp -r ${slave-build.kernel}/dtbs/overlays/ /srv/tftp/

        # Копируем initrd
        cp ${slave-build.netbootRamdisk}/initrd /srv/tftp/
      '';
    };
  };
}
