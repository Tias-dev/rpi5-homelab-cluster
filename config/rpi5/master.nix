{pi-lib, ...}: {
  config = pi-lib.mkRpi5 {
    username = "master-pi";
    hostname = "master-host";
  };
}
