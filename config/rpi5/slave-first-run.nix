#
# Видимо по умолчанию сетевая загрузка отключена, поэтому надо 1 раз запустить рабочую ноду с данной конфигурацией с sd карты
# Здесь помимо основного конфига есть 1 сервис, который при запуске патчит параметры запуска(добавляет сетевую загрузку)
#
{pi-lib, ...}: {
  config = pi-lib.mkRpi5 {
    username = "slave-pi";
    hostname = "slave-host-initial";
    addSdImage = true;
    extraModules = [
      ({pkgs, ...}: let
        # Desired EEPROM configuration
        # boot order(right to left):
        # 1 -- sd-card
        # 6 -- nvme
        # 4 -- usb
        # 2 -- network
        # f -- next cycle
        desiredBootConf = pkgs.writeText "boot.conf" ''
          [all]
          BOOT_UART=1
          POWER_OFF_ON_HALT=1
          BOOT_ORDER=0xf2461
        '';
      in {
        # Ensure the EEPROM utility and dependencies are available
        environment.systemPackages = [pkgs.raspberrypi-eeprom];

        systemd.services.rpi-eeprom-config = {
          description = "Update Raspberry Pi 5 EEPROM configuration";
          wantedBy = ["multi-user.target"];
          after = ["local-fs.target"];

          # rpi-eeprom-update relies on standard CLI tools in PATH
          path = with pkgs; [
            raspberrypi-eeprom
            coreutils
            gnugrep
            gawk
            gnused
            findutils
            diffutils
            util-linux
            pciutils
            kmod
          ];

          # # Adjust BOOTFS if your firmware partition is mounted elsewhere (e.g., /boot)
          # environment = {
          #   BOOTFS = "/boot/firmware";
          #   FIRMWARE_RELEASE_STATUS = "default";
          # };

          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };

          script = ''
            set -euo pipefail

            # Skip gracefully if not running on a Raspberry Pi with EEPROM support
            if [ ! -e /dev/vcio ] && [ ! -d /proc/device-tree/chosen/bootloader ]; then
              echo "No Raspberry Pi bootloader interface detected; skipping."
              exit 0
            fi

            CURRENT_CONF=$(mktemp)
            trap 'rm -f "$CURRENT_CONF"' EXIT

            # Read current active EEPROM configuration
            rpi-eeprom-config > "$CURRENT_CONF"

            # Only stage an update if the configuration actually differs
            if ! diff -u "$CURRENT_CONF" "${desiredBootConf}"; then
              echo "EEPROM configuration mismatch detected. Staging update..."
              rpi-eeprom-config --apply "${desiredBootConf}"
              echo "EEPROM update staged. Reboot required to apply."
            else
              echo "EEPROM configuration is already up to date."
            fi
          '';
        };
      })
    ];
  };
}
