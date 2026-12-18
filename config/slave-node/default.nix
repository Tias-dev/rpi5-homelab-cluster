# slave нода, должна:
# 1. Иметь возможнось сетевой загрузки (./boot.nix)
# 2. Крутить k3s в режиме агента(рабочего) (./k3s.nix)
# 3. Иметь уникальный hostname(иначе не получится зарегистрировать в кластере ноды с одинаковым hostname) (./network.nix)
# 4. Сохранять скачанные образы подов в сетевой папке мастера(т.к. она имеет постоянное хранилище(например, nvme диск)), причем важно, чтобы рабочие должны переиспользовать скачанные образы, а не создавать копии (./nfs.nix, ./docker-registry.nix)
{
  config.flake.modules.nixos.kube-slave = {lib, ...}: {
    options = {
      master-node-address = lib.mkOption {
        type = lib.types.str;
        description = "Ip address of master node";
      };
    };
    config = {
      # Отключаем nix-daemon на рабочих, т.к. они вообще им не будут пользоваться(вся конфигурация собирается на мастере)
      nix.enable = false;
    };
  };
}
