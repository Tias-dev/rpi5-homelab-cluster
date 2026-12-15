{
  config.flake.modules.nixos.kube-slave = {
    config,
    pkgs,
    ...
  }: {
    # Настройка сетевого диска
    # Точка монтирования общего NFS-раздела с мастера
    fileSystems."/mnt/nfs-k3s" = {
      # Тут формат <ip-адрес мастера>:<путь к монтируемой папке>
      device = "${config.master-node-address}:/mnt/nvme/k3s-workers";
      fsType = "nfs";
      options = ["nfsvers=4.2" "noatime" "nodiratime" "hard" "_netdev"];
    };

    systemd.services.prepare-k3s-storage = {
      description = "Bind-mount node-specific directories from NFS for k3s";
      # В имени systemd сервиса, который монтирует папку по пути /mnt/nfs-k3s:
      # \x2d -- это экранированный '-'
      # '-' -- это экранированный '/'
      requires = ["mnt-nfs\\x2dk3s.mount" "set-dynamic-hostname.service"];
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
  };
}
