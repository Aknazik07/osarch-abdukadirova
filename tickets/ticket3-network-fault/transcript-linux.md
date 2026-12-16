# Ticket 3 — Linux Transcript (ens33 / Netplan)

## Environment & Baseline
- OS: Ubuntu Desktop (VMware virtual machine, user aknazik)
- Interface: ens33
- Network / Subnet: 192.168.220.0/24
- Static IPv4: 192.168.220.150/24
- Default Gateway / DNS: 192.168.220.2
- Netplan Config: /etc/netplan/00-installer-config.yaml

Before introducing the fault, ens33 had a working static IP (192.168.220.150/24), a default route via 192.168.220.2, and working ICMP/DNS connectivity (8.8.8.8 and google.com).

## Introducing the Fault
In /etc/netplan/00-installer-config.yaml, the routes block (to: default -> via: 192.168.220.2) was commented out and applied via sudo netplan apply.

Resulting symptoms:
- ip addr still showed 192.168.220.150/24 on ens33.
- ip route had no default via 192.168.220.2 entry (only the local 192.168.220.0/24 subnet route).
- ping -c 4 8.8.8.8 failed (Network is unreachable).
- ping -c 4 google.com failed (Temporary failure in name resolution).

## Diagnosis, Dead End & Recovery
1. Checked interface status and routing table (ip addr, ip route) and confirmed the missing default route while the local 192.168.220.0/24 route remained active.
2. Tested a temporary route addition to confirm the root cause:
   `bash
   sudo ip route add default via 192.168.220.2
   ping -c 4 8.8.8.8
   ping -c 4 google.com
Connectivity worked temporarily, proving the missing default route was the cause.
3. Hit a dead end when trying to return to a clean netplan state: ran `sudo netplan apply` while the temporary route was already present (`sudo ip route del default` was needed first to clear the manual route cleanly before re-applying netplan).
4. Restored the `routes` configuration (`to: default`, `via: 192.168.220.2`) in `/etc/netplan/00-installer-config.yaml` and applied it.
5. Hit a second minor snag when `sudo reboot` was blocked by an active graphical session; rebooted the VM cleanly from the desktop/VM menu and verified persistence afterward.

## Verification
After reboot and restoring `/etc/netplan/00-installer-config.yaml`:
- `ip addr` showed `192.168.220.150/24` on `ens33` (`state UP`).
- `ip route` showed `default via 192.168.220.2 dev ens33 proto static` and `192.168.220.0/24 dev ens33 proto kernel scope link src 192.168.220.150`.
- `ping -c 4 8.8.8.8` succeeded with `0% packet loss`.
- `ping -c 4 google.com` resolved and succeeded with `0% packet loss`.

## Evidence

Text command output is saved in `evidence/linux-evidence.txt`, alongside key screenshots in `evidence/`:

- `evidence/linux-evidence.txt`: terminal log (`script`) containing `ip route`, `ping -c 4 8.8.8.8`, `ping -c 4 google.com`, `/etc/netplan/00-installer-config.yaml`, and `ip addr`
- `evidence/linux-00-baseline.png`: working baseline before introducing the fault
- `evidence/linux-08-dead-end-and-temp-fix.png`: missing default route, dead end with `netplan apply`, and temporary `ip route add` test
- `evidence/linux-12-after-reboot.png`: persistent default route and working `ping` after reboot
