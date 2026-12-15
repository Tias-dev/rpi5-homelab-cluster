{
  config.flake.modules.nixos.kube-master = {
    services.dnsmasq.settings = {
      # Включаем встроенный TFTP-сервер
      enable-tftp = true;
      tftp-root = "/srv/tftp";
    };
  };
}
