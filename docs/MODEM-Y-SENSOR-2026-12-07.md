# Modem and motion sensor on the OnePlus 11, 2026-12-07

Notes for the two questions the owner asked: what is missing for telephony and whether automatic
rotation is possible. Everything here was measured on the phone, not read from memory.

## Modem: it boots, but there is no channel

```
$ for r in /sys/class/remoteproc/*; do echo "$(cat $r/name): $(cat $r/state)"; done
cdsp: offline
modem: offline        <- fw qcom/sm8550/oneplus/salami/modem.mdt
adsp: running

$ echo start > /sys/class/remoteproc/remoteproc1/state     # the modem node
$ dmesg | tail -3
remoteproc1: powering up modem
remoteproc1: Booting fw image qcom/sm8550/oneplus/salami/modem.mdt, size 6364
remoteproc1: remote processor modem is now up
failed to announce new service

$ ls /dev/qrtr*
ls: /dev/qrtr*: No such file or directory
```

- The modem firmware is extracted and loads: the remoteproc goes to `running`.
- The kernel has `CONFIG_QRTR=y`, `CONFIG_QRTR_SMD`, `CONFIG_RPMSG_QCOM_GLINK`, `CONFIG_RPMSG_QCOM_SMD`.
- What fails is the **transport**: the modem announces no service (`failed to announce new service`)
  and no QRTR node appears, so no QMI client can talk to it. The glink/SMD channels for the modem
  are not described in the mainline device tree.
- Even with the transport, telephony needs a QMI stack (ModemManager plus libqmi) and a SIM;
  ModemManager is not installed in this rootfs.

What it would take: declare the modem glink-edge/channels in the DT (kernel rebuild, boot_b), get
QRTR up, then install ModemManager. None of it is done for any sm8550 mainline port that we know of;
the published sm8550 work stops before telephony.

## Motion sensor: not on the application processor bus

- `/sys/bus/iio/devices` is empty: no IIO driver is bound, although `st_lsm6dsx` ships as a module.
- The AP I2C buses only expose: `hall-ist8801` (down/up, the slider), `nxp-nci` (NFC), `s3908`,
  two `tfa9873` speaker amplifiers. No accelerometer or gyroscope anywhere.
- The vendor DTBO (dumped read-only from `/dev/sde49`, `dtbo_b`) does not declare an IMU either:
  its only `gyro` nodes belong to the camera OIS. The `oplus,sensor-devinfo` node is an empty
  hook; the vendor driver feeds the sensors from the ADSP/SSC side.

An I2C scan of every Geni bus of the application processor (i2c-6..9) confirms it: the only
addresses present are 0x0c/0x0d (bus 6), 0x4b (bus 8, in use by `s3908`) and 0x0e/0x34/0x35
(bus 9, the two `tfa9873` amplifiers). Nothing on 0x68/0x69/0x6a/0x6b, where every LSM6DSx,
BMI160 and ICM426xx lives.

So automatic rotation is not a configuration change: the IMU is behind the sensor core (SSC), and
there is no mainline client for it. Making it work means writing an SSC/QMI sensor client, which is
a development project of weeks, not a rebuild. Rotating by hand from Settings stays as it is.
