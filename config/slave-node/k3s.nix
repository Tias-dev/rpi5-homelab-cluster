{
  config.flake.modules.nixos.kube-slave = {
    pkgs,
    config,
    ...
  }: {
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
      after = [
        "network-online.target"
        "set-dynamic-hostname.service" # (./network.nix)
        "prepare-k3s-storage.service" # (./nfs.nix)
      ];
      requires = ["prepare-k3s-storage.service"];
      wants = ["network-online.target"];
      # Добавляем fuse-overlayfs в PATH сервиса k3s, чтобы containerd его нашел
      path = [pkgs.fuse-overlayfs];
    };
  };
}
