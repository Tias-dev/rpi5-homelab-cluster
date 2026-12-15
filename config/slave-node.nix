# slave нода, должна:
# 1. Иметь возможнось сетевой загрузки
# 2. Крутить k3s в режиме агента(рабочего)
# 3. Иметь уникальный hostname(иначе не получится зарегистрировать в кластере ноды с одинаковым hostname)
# 4. Сохранять скачанные образы подов в сетевой папке мастера(т.к. она имеет постоянное хранилище(например, nvme диск)), причем важно, чтобы рабочие должны переиспользовать скачанные образы, а не создавать копии
{
  config.flake.modules.nixos.kube-slave = {
    pkgs,
    config,
    lib,
    ...
  }: {
    options.master-node-address = lib.mkOption {
        type = lib.types.str;
        description = "Ip address of master node";
    };
    config = {
      # 1. Подключаем сетевую загрузку
      boot.supportedFilesystems = ["nfs"];
      # 2. Включаем k3s в режиме агента
      services.k3s = {
        enable = true;
        role = "agent";
        # Укажите статический IP вашей мастер-ноды в локальной сети
        serverAddr = "https://${config.master-node-address}:6443"; # TODO

        # Передаем токен, полученный на шаге 1
        # Внимание: это поместит токен в /nix/store в открытом виде.
        # Для закрытой локальной сети это допустимо, либо используйте tokenFile.
        # На мастер ноде этот токен хранится по пути /var/lib/rancher/k3s/server/node-token
        token = "K10xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx::server:xxxxxxxx";

        extraFlags = [
          "--node-label role=worker" # Опционально: добавляем метку, чтобы легко отличать воркеров в k8s
          "--snapshotter=fuse-overlayfs" # Переключаем на fuse-overlayfs для работы поверх nfs
        ];
      };
      environment.systemPackages = [pkgs.fuse-overlayfs]; # для containerd поверх nfs

      # Открываем порты для взаимодействия между нодами (Flannel и Kubelet)
      networking.firewall.allowedTCPPorts = [10250];
      networking.firewall.allowedUDPPorts = [8472];

      # Гарантируем, что k3s стартует только после получения IP и установки hostname
      systemd.services.k3s = {
        after = ["network-online.target" "set-dynamic-hostname.service" "prepare-k3s-storage.service"];
        requires = ["prepare-k3s-storage.service"];
        wants = ["network-online.target"];
        # Добавляем fuse-overlayfs в PATH сервиса k3s, чтобы containerd его нашел
        path = [pkgs.fuse-overlayfs];
      };

      # 3. Создание уникального hostname из MAC адреса сетевой карты
      # Отключаем статический hostname
      networking.hostName = "";

      systemd.services.set-dynamic-hostname = {
        description = "Set unique hostname based on eth0 MAC address";
        wantedBy = ["network-pre.target"];
        before = ["network-pre.target" "k3s.service"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          # Берем MAC-адрес eth0, убираем двоеточия (получится что-то вроде d83add123456)
          MAC=$(cat /sys/class/net/eth0/address | tr -d ':')
          hostnamectl set-hostname "rpi-worker-$MAC"
        '';
      };

      # 4.1 Настройка сетевого диска
      # Точка монтирования общего NFS-раздела с мастера
      fileSystems."/mnt/nfs-k3s" = {
        # TODO: заменить на реальный ip адрес
        device = "${config.master-node-address}:/mnt/nvme/k3s-workers"; # Тут формат <ip-адрес мастера>:<путь к монтируемой папке>
        fsType = "nfs";
        options = ["nfsvers=4.2" "noatime" "nodiratime" "hard" "_netdev"];
      };

      systemd.services.prepare-k3s-storage = {
        description = "Bind-mount node-specific directories from NFS for k3s";
        requires = ["mnt-nfs\\x2dk3s.mount" "set-dynamic-hostname.service"]; # \x2d -- это экранированный '-'
        after = ["mnt-nfs\\x2dk3s.mount" "set-dynamic-hostname.service"];
        before = ["k3s.service"];
        wantedBy = ["k3s.service"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          NODE_DIR="/mnt/nfs-k3s/$(hostname)"

          # Создаем персональные папки узла на NVMe мастера
          mkdir -p "$NODE_DIR/rancher-var" "$NODE_DIR/rancher-node"
          mkdir -p /var/lib/rancher /etc/rancher/node

          # Привязываем их к системным путям воркера
          ${pkgs.util-linux}/bin/mount --bind "$NODE_DIR/rancher-var" /var/lib/rancher
          ${pkgs.util-linux}/bin/mount --bind "$NODE_DIR/rancher-node" /etc/rancher/node
        '';
      };
      # 4.2 Настройка k3s на использование docker-registry на мастер ноде
      # Настройкой ниже мы просто дописываем в файл /etc/rancher/k3s/registries.yaml текст
      environment.etc."rancher/k3s/registries.yaml".text = ''
        mirrors:
          docker.io:
            endpoint:
              - "http://${config.master-node-address}:5000"
      '';
    };
  };
}
