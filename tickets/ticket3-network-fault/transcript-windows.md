The default route (routes: - to: default via: 192.168.220.2) was commented out in /etc/netplan/00-installer-config.yaml, so the machine had an address but no gateway.

## Evidence

Text log and screenshots are in evidence/, in the order the commands were run:

- linux-evidence.txt: plain-text terminal log (script) capturing post-fix verification commands and Netplan config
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
