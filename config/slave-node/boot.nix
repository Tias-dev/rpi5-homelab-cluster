{
  config.flake.modules.nixos.kube-slave = {modulesPath, ...}: {
    imports = ["${modulesPath}/installer/netboot/netboot-minimal.nix"]; # Подключаем возможность сетевой загрузки
    config = {
      # Подключаем сетевую загрузку
      boot.supportedFilesystems = ["nfs"];
    };
  };
}
