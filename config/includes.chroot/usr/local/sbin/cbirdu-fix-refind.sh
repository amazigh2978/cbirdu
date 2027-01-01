#!/bin/sh
U=$(findmnt -no UUID /)
printf "%s\n" "\"Boot with standard options\"  \"root=UUID=$U ro quiet splash modprobe.blacklist=nouveau nvidia-drm.modeset=1\"" > /boot/refind_linux.conf
cp /usr/share/cbirdu/genet-refind.png /.VolumeIcon.png 2>/dev/null
cp /usr/share/cbirdu/genet-refind.png /boot/.VolumeIcon.png 2>/dev/null
for d in $(lsblk -lnpo NAME,FSTYPE | awk '$2=="vfat"{print $1}'); do
  mkdir -p /run/cbirdu-esp
  if mount -o ro "$d" /run/cbirdu-esp 2>/dev/null; then
    if [ -d /run/cbirdu-esp/EFI/refind/icons ]; then
      umount /run/cbirdu-esp
      mount "$d" /run/cbirdu-esp && cp /usr/share/cbirdu/genet-refind.png /run/cbirdu-esp/EFI/refind/icons/os_cbirdu.png
      umount /run/cbirdu-esp
      break
    fi
    umount /run/cbirdu-esp
  fi
done
systemctl disable cbirdu-refind.service
