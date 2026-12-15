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
      # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)
      networking.firewall.allowedTCPPorts = [6443 10250];
      networking.firewall.allowedUDPPorts = [8472]; # Открываем порты для k3s (API, Flannel VXLAN, Kubelet metrics)
    };
  };
}
