{
  pi-lib,
  config,
  ...
}: {
  config = pi-lib.mkRpi5 {
    username = "master-pi";
    hostname = "master-host";
    extraModules = [
      config.flake.modules.nixos.kube-master
      # config.flake.modules.nixos.tailscale # Для возможности создать приватную сеть с мастер узлом
      {
        kube-master = {
          netboot-slave-configuration = config.flake.nixosConfigurations.slave-host;
          lan-subnet = "192.168.8.0";
        };
      }
    ];
  };
}
