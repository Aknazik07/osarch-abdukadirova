Aknazik:
# Transcript: Linux (Ubuntu Desktop, interface ens33)

Ticket: Ticket 3, "The intern cannot see the shared folder"
Machine: Ubuntu 64-bit VM (VMware), user aknazik
Method: command line only (bash). Commands are listed in the order they were run. Dead ends are kept on purpose.

Baseline before the fault: ip addr, ip route, ping 8.8.8.8 and ping google.com all worked (address 192.168.220.128/24 via DHCP, default via 192.168.220.2). Evidence: linux-00-baseline.png.

## Diagnostic table

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ping -c 4 google.com | 4 replies, to see whether the complaint reproduces | Temporary failure in name resolution | Complaint reproduced. Looks like DNS (first hypothesis). |
| ping -c 4 8.8.8.8 | Replies if only DNS is broken, otherwise a deeper problem | connect: Network is unreachable | Not only DNS. "Unreachable" means the system has no route to send packets at all. |
| ip addr | ens33 UP with a 192.168.x.x address | ens33 UP, 192.168.220.150/24 | Layers 1 and 2 are fine. The address is static, not the DHCP one from before. |
| ip route | default via <gateway> dev ens33 | Only 192.168.220.0/24 dev ens33 proto kernel | No default route. This explains "Network is unreachable". The DNS error was only a symptom. |
| sudo netplan apply | Re-reading the network config might bring the default route back | No errors | Dead end: nothing changed. The config itself must lack the gateway. |
| ip route | default appears | Still no default | Confirms the dead end. |
| ping -c 4 8.8.8.8 | Replies | Network is unreachable | No change. |
| ping -c 4 google.com | Replies | Temporary failure in name resolution | No change. DNS is not the cause. |
| sudo ip route add default via 192.168.220.2 | Route appears | No errors | Temporary fix, using the gateway from the working baseline. |
| ip route | default via 192.168.220.2 | default via 192.168.220.2 dev ens33 present | Route added by hand (no proto static). |
| ping -c 4 8.8.8.8 | 4 replies | 4 replies, 0% loss | Connectivity restored. Will not survive a reboot. |
| ping -c 4 google.com | 4 replies | 4 replies, 0% loss | DNS works, so the fault was routing, not DNS. |
| sudo cat /etc/netplan/00-installer-config.yaml | A routes / gateway entry | routes, to: default, via: 192.168.220.2 all commented out with # | The actual cause. The gateway is disabled in the config. |
| sudo nano /etc/netplan/00-installer-config.yaml | Uncomment the three lines | Removed the # from routes, to, via | Config edited. |
| sudo cat /etc/netplan/00-installer-config.yaml | Three active lines, correct indentation | routes: / - to: default / via: 192.168.220.2 correct | Ready to apply. |
| sudo ip route del default | Manual route removed | No errors | Removing the temporary fix so that only the config is tested. |
| p route | (typo) | p: command not found | Typo, kept for honesty. |
| ip route | default gone | Only 192.168.220.0/24 | Original fault reproduced. |
| sudo netplan apply | Config applied, route returns | No errors | Applied. |
| ip route | default via 192.168.220.2 proto static | default via 192.168.220.2 dev ens33 proto static | Route now comes from the config (proto static). |
| ping -c 4 8.8.8.8 | 4 replies | 4 replies, 0% loss | Works. |
| ping -c 4 google.com | 4 replies | 4 replies, 0% loss | Works. |
| sudo reboot | VM reboots | Operation inhibited by "aknazik"... user session inhibited | Dead end: the open graphical session blocks the reboot. |
| Restart from the power menu (bypasses the inhibitor, as the error message suggested) | VM reboots | Rebooted | Workaround worked. |
| ip route | default via 192.168.220.2 proto static | default via 192.168.220.2 dev ens33 proto static | The route is loaded from the config at boot. |

Aknazik:
| ping -c 4 8.8.8.8 | 4 replies | 4 replies, 0% loss | Works after reboot. |
| ping -c 4 google.com | 4 replies | 4 replies, 0% loss | Fix survives a reboot. |

## Root cause (one line)

The default route (routes: - to: default via: 192.168.220.2) was commented out in /etc/netplan/00-installer-config.yaml, so the machine had an address but no gateway.

## Evidence

Screenshots are in evidence/:

- linux-00-baseline.png: working state before the fault
- linux-01-02-ping-broken.png: both pings failing
- linux-03-ip-addr.png: ip addr
- linux-04-ip-route.png: ip route without default
- linux-08-dead-end-and-temp-fix.png: netplan apply dead end, manual route, pings working
- linux-09-netplan-cause-and-fix.png: config before and after editing
- linux-10-netplan-fixed-and-applied.png: route removed, config applied, proto static, pings
- linux-12-after-reboot.png: route and pings after reboot
- ## Evidence

Screenshots are in evidence/, in the order the commands were run:

- linux-00-baseline.png: working state before the fault
- linux-01-ping-google.png: ping google.com fails (name resolution)
- linux-02-ping-8888.png: ping 8.8.8.8 fails (network unreachable)
- linux-03-ip-addr.png: ip addr, address is present
- linux-04-ip-route.png: ip route, no default route
- linux-05-route-add.png: manual default route added
- linux-06-ping-8888.png: ping 8.8.8.8 works after the manual route
- linux-07-ping-google.png: ping google.com works after the manual route
- linux-08-dead-end-and-temp-fix.png: netplan apply dead end, manual route, pings working
- linux-09-netplan-cause.png: config with routes commented out (the actual cause)
- linux-10-netplan-fixed.png: config after uncommenting routes
- linux-11-fixed-and-applied.png: manual route removed, config applied, proto static
- linux-12-ping-after-apply.png: pings working with the route from the config
- linux-12-after-reboot.png: route and pings after reboot
