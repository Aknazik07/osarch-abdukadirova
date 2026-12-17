# Transcript: Windows (Windows 11, adapter Ethernet0)

Ticket: Ticket 3, "The intern cannot see the shared folder"
Machine: Windows 11 x64 VM (VMware)
Method: command line only (CMD, run as Administrator). Commands are listed in the order they were run.

Baseline before the fault: ipconfig /all, route print -4, ping 8.8.8.8 and ping google.com all worked (address 192.168.220.129, gateway 192.168.220.2, DNS 192.168.220.2, default route 0.0.0.0 via 192.168.220.2). Evidence: windows-00-baseline-ipconfig.png, windows-00-baseline-route-pings.png.

## Diagnostic table

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ping -n 4 google.com | 4 replies, to see whether the complaint reproduces | Ping request could not find host google.com. Please check the name and try again. | Complaint reproduced. The name is not turned into an address. First hypothesis: DNS. |
| ping -n 4 8.8.8.8 | Replies if only DNS is broken, otherwise a deeper problem | 4 replies, 0% loss | Connectivity by IP works, so the adapter, address and gateway are fine. Only name resolution is broken. |
| ipconfig /all | DNS Servers 192.168.220.2, as in the baseline | DNS Servers: 192.168.220.99 | The DNS server address was changed. Main suspect. The gateway is still 192.168.220.2. |
| nslookup google.com | An IP address for google.com | DNS request timed out (several times), Server: Unknown, Address: 192.168.220.99 | The configured DNS server does not answer. |
| nslookup google.com 8.8.8.8 | An answer, if only the configured server is at fault | Non-authoritative answer with the addresses of google.com | DNS itself works elsewhere. The problem is the DNS address set on the adapter, not the internet. |
| netsh interface ip set dns name="Ethernet0" dhcp | DNS goes back to being taken from DHCP | No errors | The manual DNS entry is removed. The setting is stored in the adapter configuration, so it is persistent. |
| ipconfig /all | DNS Servers 192.168.220.2 | DNS Servers: 192.168.220.2 | Matches the baseline. |
| ping -n 4 google.com | 4 replies | 4 replies, 0% loss | Name resolution works again. |
| nslookup google.com | An address from server 192.168.220.2 | Address: 192.168.220.2, answer 142.251.127.102 | DNS works. Server: Unknown only means the DNS server has no reverse record. .localdomain is the adapter's DNS suffix. |
| shutdown /r /t 0 | Windows restarts | Restarted | Testing that the fix survives a reboot. |
| ipconfig /all (after reboot) | DNS Servers still 192.168.220.2 | DNS Servers: 192.168.220.2, new lease obtained 13:29:30 | Setting persists. The new lease time confirms a real reboot. |
| ping -n 4 google.com (after reboot) | 4 replies | 4 replies (142.251.127.113), 0% loss | Works after reboot. |
| nslookup google.com (after reboot) | An address from 192.168.220.2 | Address: 192.168.220.2, answer 142.251.127.113 | Fix survives a reboot. |

## Root cause (one line)

The DNS server of the adapter Ethernet0 was set manually to 192.168.220.99, a server that does not exist, so names could not be resolved while the connection by IP kept working.

## Evidence

Text log and screenshots are in evidence/, in the order the commands were run:

- windows-evidence.txt: plain-text CMD output capturing post-fix verification (starts with ipconfig /all confirming DHCP enabled, IPv4 192.168.220.129, gateway and DNS 192.168.220.2)
- windows-00-baseline-ipconfig.png: baseline ipconfig /all
- windows-00-baseline-route-pings.png: baseline routes and pings
- windows-01-02-ping-broken.png: ping google.com fails, ping 8.8.8.8 works
- windows-03-ipconfig.png: ipconfig /all, DNS server is 192.168.220.99
- windows-04-nslookup.png: nslookup google.com, request timed out
- windows-05-nslookup-8888.png: nslookup google.com 8.8.8.8, answer received
- windows-06-fix-applied.png: netsh ... dhcp, ipconfig /all, ping
- windows-06-fix-and-verify.png: ping and nslookup after the fix
- windows-07-after-reboot.png: ipconfig /all, ping, nslookup after reboot
