{
  config.flake.modules.nixos.kube-slave = {
    config = {
      # Подключаем сетевую загрузку
      boot.supportedFilesystems = ["nfs"];
    };
  };
}
