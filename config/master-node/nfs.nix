{
  config.flake.modules.nixos.kube-master = {config, ...}: {
    config = {
      # Настройка nfs (network filesystem) для хранения данных подов
      services.nfs.server = {
        enable = true;
        # Локальная подсеть (обычно, 192.168.1.0/24)
        exports = ''
          /mnt/nvme/k3s-workers ${config.kube-master.lan-subnet}/${toString config.kube-master.lan-subnet-mask}(rw,sync,no_subtree_check,no_root_squash,fsid=1)
          /srv/nfs/nix-store ${config.kube-master.lan-subnet}/${toString config.kube-master.lan-subnet-mask}(ro,no_subtree_check,nohide,insecure,fsid=2)

        '';
      };

      networking.firewall.allowedTCPPorts = [111 2049]; # Открываем порты для NFSv4

      # Создаем базовую директорию на NVMe
      systemd.tmpfiles.rules = [
        "d /mnt/nvme/k3s-workers 0755 root root -"
      ];

      # ВАЖНО: Чтобы диск смонтировался, на нем должна быть файловая система, которой по умолчанию нет. В этот раз я сделал там ext4 ручками, но в будущем можно будет добавить disko для автоматической разметки
      # nfs использует папку /mnt/nvme/k3s-workers, но т.к. корнем у узла является sd-карта, то эта папка создастся именно на ней
      # Чтобы данные сохранялись на nvme диске, надо его примонтировать по пути /mnt/nvme
      fileSystems."/mnt/nvme" = {
        device = "/dev/disk/by-id/nvme-TS256GMTE300S_J979410248"; # стандартное имя для nvme диска. Если дисков несколько, то их имена могут менятся(зависят от порядка подключения). В этом случае лучше использовать метки(label), они жестко привязываются к диску, но это требует ручной простановки
        fsType = "ext4";
        autoFormat = true; # Ставим autoformat для автоматического форматирования нового диска(в device желательно диск по его id)
        options = ["defaults"];
      };

      # Запускаем nfs сервер только после монтирования nvme диска
      systemd.services.nfs-server = {
        after = ["mnt-nvme.mount" "srv-nfs-nix\\x2dstore.mount"];
        requires = ["mnt-nvme.mount" "srv-nfs-nix\\x2dstore.mount"];
      };

      # Экспортируем /nix/store для рабочих
      fileSystems."/srv/nfs/nix-store" = {
        device = "/nix/store";
        fsType = "none";
        options = ["bind" "ro"];
      };
    };
  };
}
