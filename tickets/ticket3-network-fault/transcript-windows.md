# Ticket 3 — Windows Transcript (Ethernet0 / Broken DNS)

- OS: Windows 11 (VMware virtual machine, user aknaz)
- Interface: Ethernet0
- Network / Subnet: 192.168.220.0/24
- Fault Introduced: Static unreachable DNS server (192.168.220.99) configured on Ethernet0 while IPv4 routing remained intact.

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| ipconfig /all | Valid IPv4 in 192.168.220.0/24, gateway 192.168.220.2, working DNS server | Valid IPv4 and gateway, but DNS server set to 192.168.220.99 | Layer 2/3 addressing looks intact; DNS server address is suspicious |
| route print -4 | Default route (0.0.0.0) via 192.168.220.2 | Default route present via 192.168.220.2 | Routing table is intact; traffic should leave the local subnet |
| ping -n 4 8.8.8.8 | 4 replies, 0% loss | 4 replies, 0% loss | IP routing and default gateway work properly; issue is not Layer 3 |
| ping -n 4 google.com | Resolve google.com and receive 4 replies | Ping request could not find host google.com. Please check the name and try again. | Name resolution (DNS) is broken even though IP reachability works |
| nslookup google.com | Return IP address for google.com | Timed out against 192.168.220.99 | Configured DNS server on Ethernet0 is unreachable |
| nslookup google.com 8.8.8.8 | Return IP address using external resolver | Valid DNS response returned via 8.8.8.8 | External DNS is reachable; fault is isolated to the configured DNS address (192.168.220.99) |
| netsh interface ip set dns name="Ethernet0" dhcp | Reset DNS assignment on Ethernet0 to DHCP | Command completed without error | DNS configuration restored to automatic DHCP |
| shutdown /r /t 0 | Reboot VM to verify fix persists | VM rebooted cleanly | Ready for post-reboot verification |
| ipconfig /all (after reboot) | DNS no longer 192.168.220.99 | IPv4 192.168.220.129, Gateway 192.168.220.2, DNS 192.168.220.2 (DHCP enabled) | DHCP DNS persisted across reboot |
| ping -n 4 8.8.8.8 (after reboot) | 4 replies, 0% loss | 4 replies, 0% loss | IP connectivity confirmed after reboot |
| ping -n 4 google.com (after reboot) | Resolve and reply, 0% loss | Resolved and replied with 0% loss | Name resolution confirmed after reboot |
| nslookup google.com (after reboot) | Valid answer from default DNS | Valid answer returned | Windows fault resolved and verified |

## Evidence
- evidence/windows-evidence.txt: CMD output for ipconfig /all, route print -4, ping -n 4 8.8.8.8, ping -n 4 google.com, nslookup google.com, and nslookup google.com 8.8.8.8
- evidence/windows-00-baseline-ipconfig.png: working baseline configuration on Ethernet0
- evidence/windows-05-nslookup-8888.png: timeout against 192.168.220.99 and successful lookup via 8.8.8.8
- evidence/windows-07-after-reboot.png: DHCP DNS and ping / nslookup verified after reboot
