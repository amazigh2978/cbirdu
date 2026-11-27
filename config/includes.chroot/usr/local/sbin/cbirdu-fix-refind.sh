#!/bin/sh
U=$(findmnt -no UUID /)
printf "%s\n" "\"Boot with standard options\"  \"root=UUID=$U ro quiet splash modprobe.blacklist=nouveau nvidia-drm.modeset=1\"" > /boot/refind_linux.conf
systemctl disable cbirdu-refind.service
