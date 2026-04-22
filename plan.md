1. **Create custom RAUC OTA layer in `layer/custom-rauc-ota`**
   - Create `layer/custom-rauc-ota/custom-rauc-ota.yaml`.
   - Define the layer in `custom-rauc-ota.yaml`. Use `X-Env-Layer-Requires: image-rota,rpi-boot-firmware` to ensure correct base.
   - Override `rootfs_type` to `ext4` and pass `IGconf_fs_ext4_mkfs_args="-F -b 4096"` in the layer configuration.
   - Use `customize-hooks` to install `rauc` via mmdebstrap, then copy custom configs to the build chroot using `$1/...` paths.
   - Create `layer/custom-rauc-ota/assets` for static files.
   - Use `read_file` to verify the creation and contents of `layer/custom-rauc-ota/custom-rauc-ota.yaml`.

2. **RAUC Integration & Backend**
   - Create `layer/custom-rauc-ota/assets/system.conf` specifying `bootloader=custom`, with parent relationships for `slot.rootfs.0/1` and `slot.boot.0/1`.
   - Create `layer/custom-rauc-ota/assets/rauc-custom-tryboot.sh`. Implement the `get-primary`, `set-primary`, `get-state`, `set-state` using `vcmailbox 0x00038064 4 0 1` for `set-state` and `/proc/device-tree/chosen/bootloader/partition` for `get-state`.
   - Verify contents of the newly created files (`layer/custom-rauc-ota/assets/system.conf`, `layer/custom-rauc-ota/assets/rauc-custom-tryboot.sh`) using `read_file`.

3. **Firmware Routing Configuration**
   - Create `layer/custom-rauc-ota/assets/autoboot.txt` configured with `tryboot_a_b=1` and standard routing blocks.
   - Since `config.txt` is installed by `rpi-boot-firmware` using templates, we'll append to it via a customize hook in `custom-rauc-ota.yaml`:
     `echo "[boot_partition=2]\ncmdline=cmdline-rootfs-A.txt\n[boot_partition=3]\ncmdline=cmdline-rootfs-B.txt\ndtparam=watchdog=on" >> $1/boot/firmware/config.txt`
   - Use a customize hook to create `$1/boot/firmware/cmdline-rootfs-A.txt` and `$1/boot/firmware/cmdline-rootfs-B.txt`.
   - Use `read_file` to review `layer/custom-rauc-ota/custom-rauc-ota.yaml` to ensure the hook is added properly.

4. **Hardware Watchdog & Systemd**
   - Create `layer/custom-rauc-ota/assets/watchdog.conf` containing `[Manager]` and `RuntimeWatchdogSec=10s`. The hook will copy it to `$1/etc/systemd/system.conf.d/watchdog.conf`.
   - Create `layer/custom-rauc-ota/assets/rauc-mark-good.service` to run `rauc status mark-good`.
   - Enable the service using `$BDEBSTRAP_HOOKS/enable-units "$1" rauc-mark-good` in `custom-rauc-ota.yaml`.
   - Verify the contents of `layer/custom-rauc-ota/assets/watchdog.conf` and `layer/custom-rauc-ota/assets/rauc-mark-good.service` using `read_file`.

5. **Test Build**
   - Create a test config file `config/test-rauc-ota.yaml` based on `config/trixie-minbase-ab.yaml` adding the `custom-rauc-ota` layer to the build, setting `device.layer: cm5`.
   - Run `./rpi-image-gen build -c config/test-rauc-ota.yaml` to execute a build.
   - Ensure the build finishes without errors.

6. **Pre-commit check**
   - Complete pre-commit steps to ensure proper testing, verification, review, and reflection are done.

7. **Submit Changes**
   - Submit the change once all the steps are implemented successfully.
