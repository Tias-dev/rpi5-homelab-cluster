# master нода, должна:
# 1. Крутить k3s в режиме сервера (./k3s.nix)
# 2. Крутить файловый сервер, откуда рабочие ноды будут скачивать образ системы (./tftp.nix)
# 3. Крутить proxyDHCP сервер, чтобы отправлять рабочим адрес файлового сервера и другой сетевой инфы, когда они отправляют dhcp запрос на получения ip адреса (./proxy-dhcp.nix)
# 4. Сохранять данные рабочих на nvme диске, туда же класть образы контейнеров (./nfs.nix)
{
  config.flake.modules.nixos.kube-master = {
    lib,
    hostname,
    ...
  }: {
    options = {
      kube-master = {
        runPods = lib.mkEnableOption "Allow master node to run pods";
        lan-subnet = lib.mkOption {
          type = lib.types.str;
          description = "LAN subnet(without mask)";
          default = "192.168.1.0";
        };
        lan-subnet-mask = lib.mkOption {
          type = lib.types.int;
          description = "LAN subnet mask size";
          default = 24;
        };
        netboot-slave-configuration = lib.mkOption {
          type = lib.types.raw;
          description = "Slave nixosConfiguration that will be used for network boot";
        };
      };
    };
    config = {
      networking.hostName = hostname;
    };
  };
}
