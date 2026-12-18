{
  config.flake.modules.nixos.kube-master = {
    config,
    lib,
    ...
  }: {
    config = {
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
      systemd.tmpfiles.rules = [
        "d ${config.services.dockerRegistry.storagePath} 0750 docker-registry docker-registry -"
      ];
      networking.firewall.allowedTCPPorts = [config.services.dockerRegistry.port]; # Для локального docker-registry

      # Если мастер также крутит поды, то дописываем ему в конфиг использование локального docker-registry
      environment.etc = lib.mkIf (config.kube-master.runPods) {
        "rancher/k3s/registries.yaml".text = ''
          mirrors:
            docker.io:
              endpoint:
                - "http://localhost:${config.services.dockerRegistry.port}"
        '';
      };
    };
  };
}
