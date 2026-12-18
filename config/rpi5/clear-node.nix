# clear node without everything for first boot with manual ops
#
{pi-lib, ...}: {
  config = pi-lib.mkRpi5 {
    username = "clear-pi";
    hostname = "clear-host";
    addSdImage = true;
    extraModules = [];
  };
}
