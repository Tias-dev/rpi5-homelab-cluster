# master нода, должна:
# 1. Крутить k3s в режиме сервера
# 2. Крутить файловый сервер, откуда рабочие ноды будут скачивать образ системы
# 3. Крутить proxyDHCP сервер, чтобы отправлять рабочим адрес файлового сервера и другой сетевой инфы, когда они отправляют dhcp запрос на получения ip адреса
# 4. Сохранять данные рабочих на nvme диске, туда же класть образы контейнеров
{
  config.flake.modules.nixos.kube-master = {
    config,
    lib,
    ...
  }: {
    # 1. k3s в режиме сервера
    options.kube-master.runPods = lib.mkEnableOptions "Allow master node to run pods";
    config = {
      services.k3s = {
        enable = true;
        role = "server";
        extraFlags = lib.mkIf (!config.kube-master.runPods) "--node-taint CriticalAddonsOnly=true:NoExecute"; # Запрещаем мастер ноде запускать поды
      };

      networking.firewall.allowedTCPPorts = [
        6443 # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)
        10250
        2049 # Открываем порты для NFSv4 (достаточно одного TCP 2049)
        5000 # Для локального docker-registry
      ];
      networking.firewall.allowedUDPPorts = [8472]; # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)

      # 4.1 Настройка nfs (network filesystem) для хранения данных подов
      services.nfs.server = {
        enable = true;
        # Локальная подсеть (обычно, 192.168.1.0/24)
        exports = ''
          /mnt/nvme/k3s-workers 192.168.1.0/24(rw,sync,no_subtree_check,no_root_squash)
        '';
      };

      # Создаем базовую директорию на NVMe
      systemd.tmpfiles.rules = [
        "d /mnt/nvme/k3s-workers 0755 root root -"
      ];

      # nfs использует папку /mnt/nvme/k3s-workers, но т.к. корнем у узла является sd-карта, то эта папка создастся именно на ней
      # Чтобы данные сохранялись на nvme диске, надо его примонтировать по пути /mnt/nvme
      fileSystems."/nmt/nvme" = {
        device = "/dev/nvme0n1"; # стандартное имя для nvme диска. Если дисков несколько, то их имена могут менятся(зависят от порядка подключения). В этом случае лучше использовать метки(label), они жестко привязываются к диску, но это требует ручной простановки
        fsType = "ext4";
        options = ["defaults"];
      };

      # Запускаем nfs сервер только после монтирования nvme диска
      systemd.services.nfs-server = {
        wants = ["mnt-nvme.mount"];
        requires = ["mnt-nvme.mount"];
      };
    };

    # 4.2 Поднимаем локальный реестр докер контейнеров, куда будем сохранять образы и откуда рабочие будет их подтягивать
    services.dockerRegistry = {
      enable = true;
      listenAddress = "0.0.0.0"; # слушаем на всех сетевых интерфейсах
      port = 5000; # слушаем на порту 5000
      storagePath = "/mnt/nvme/registry-cache"; # Здесь храним сохранённые образы

      # Включаем режим прокси-кэша для Docker Hub
      extraConfig = {
        proxy = {
          remoteurl = "https://docker.io"; # Отсутствующие образы подкачиваем с официального докер репозитория
        };
      };
    };
    # Если мастер также крутит поды, то дописываем ему в конфиг использование локального dockerRegistry
    environment.etc."rancher/k3s/registries.yaml".text = ''
      mirrors:
        docker.io:
          endpoint:
            - "http://localhost:5000"
    '';
  };
}
