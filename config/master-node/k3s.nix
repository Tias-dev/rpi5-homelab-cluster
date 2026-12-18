{
  config.flake.modules.nixos.kube-master = {
    config,
    lib,
    ...
  }: {
    # 1. k3s в режиме сервера
    config = {
      services.k3s = {
        enable = true;
        role = "server";
        extraFlags = lib.mkIf (!config.kube-master.runPods) "--node-taint CriticalAddonsOnly=true:NoExecute"; # Запрещаем мастер ноде запускать поды
      };
      systemd.services.k3s = {
        after = ["var-lib-rancher.mount"];
        wants = ["var-lib-rancher.mount"];
      };
      # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)
      networking.firewall.allowedTCPPorts = [6443 10250];
      networking.firewall.allowedUDPPorts = [8472]; # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)

      systemd.tmpfiles.rules = [
        "d /mnt/nvme/k3s-master 0750 root root -"
      ];
      fileSystems."/var/lib/rancher" = {
        device = "/mnt/nvme/k3s-master";
        fsType = "none";
        options = [
          "bind"
          "x-systemd.after=systemd-tmpfiles-setup.service" # стартуем после создания папок через tmpfiles
        ];
        depends = ["/mnt/nvme"];
      };
    };
  };
}
