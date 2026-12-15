{
  config.flake.modules.nixos.kube-slave = {config, ...}: {
    config = {
      # 4.2 Настройка k3s на использование docker-registry на мастер ноде
      # Настройкой ниже мы просто дописываем в файл /etc/rancher/k3s/registries.yaml текст
      environment.etc."rancher/k3s/registries.yaml".text = ''
        mirrors:
          docker.io:
            endpoint:
              - "http://${config.master-node-address}:5000"
      '';
    };
  };
}
