{
  pi-lib,
  config,
  ...
}: {
  config = pi-lib.mkRpi5 {
    username = "slave-pi";
    hostname = "slave-host";
    addSdImage = false;
    extraModules = [
      config.flake.modules.nixos.kube-slave
      ({
        lib,
        pkgs,
        ...
      }: {
        master-node-address = "192.168.8.146";
        netboot.enable = true;
      })
    ];
  };
}
