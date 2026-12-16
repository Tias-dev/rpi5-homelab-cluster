{
  config.flake.modules.nixos.kube-slave = {
    # Создание уникального hostname из MAC адреса сетевой карты
    # Отключаем статический hostname
    networking.hostName = "";

    systemd.services.set-dynamic-hostname = {
      description = "Set unique hostname based on end0 MAC address";
      wantedBy = ["network-pre.target"];
      before = ["network-pre.target" "k3s.service"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        # Берем MAC-адрес end0, убираем двоеточия (получится что-то вроде d83add123456)
        MAC=$(cat /sys/class/net/end0/address | tr -d ':')
        hostnamectl set-hostname "rpi-worker-$MAC"
      '';
    };
  };
}
