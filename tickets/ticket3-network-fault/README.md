# Ticket 3: "The intern cannot see the shared folder"

## 1. The request and how the faults were set up

Madina S. (Accounts) reported that the internet does not work on the two new machines and that the intern cannot open the shared folder. No pre-faulted virtual machines were provided, so I created one realistic fault on each machine myself, then diagnosed and fixed them as if I had received them blind. Before breaking anything, I recorded a working baseline and took a VM snapshot.

| Machine | Shell | Fault I introduced |
|---|---|---|
| Ubuntu Desktop (VMware), interface ens33 | bash | Static address kept, default route (routes: to: default via 192.168.220.2) commented out in /etc/netplan/00-installer-config.yaml |
| Windows 11 (VMware), adapter Ethernet0 | CMD (Administrator) | DNS server set manually to a non-existent address, 192.168.220.99, instead of 192.168.220.2 from DHCP |

## 2. Linux: what I found and how I fixed it

- Symptoms: ping google.com returned "Temporary failure in name resolution", and ping 8.8.8.8 returned "Network is unreachable".
- Dead end: looking at DNS first was a dead end because the real failure was at the routing layer; ip addr showed an address on ens33, while ip route showed no default route. Re-running netplan apply did not change the routing table on its own.
- Temporary workaround: sudo ip route add default via 192.168.220.2 restored reachability immediately, but would not survive a reboot.
- Root cause and permanent fix: the routes block in /etc/netplan/00-installer-config.yaml was commented out. Uncommenting it and running sudo netplan apply restored the route (proto static), which affects both external reachability and access to network/shared resources.
- Verification: after a reboot, the default route and pings to both 8.8.8.8 and google.com remained intact.
- Full transcript: [transcript-linux.md](transcript-linux.md)

## 3. Windows: what I found and how I fixed it

- Symptoms: ping google.com could not resolve the host, while ping 8.8.8.8 succeeded, showing basic IP reachability worked and name resolution was the issue.
- Diagnosis: ipconfig /all showed DNS Servers set to 192.168.220.99 instead of 192.168.220.2. nslookup google.com timed out against the configured server, whereas nslookup google.com 8.8.8.8 resolved it, confirming the issue was the configured DNS address rather than external name resolution itself.
- Fix: netsh interface ip set dns name="Ethernet0" dhcp returned Ethernet0 to automatic DNS assignment from DHCP, persisting on the adapter configuration.
- Verification: after a reboot, DNS remained 192.168.220.2 and both ping and nslookup worked as expected.
- Full transcript: [transcript-windows.md](transcript-windows.md)

## 4. Explanation for Madina

See [explanation.md](explanation.md) (three sentences, non-technical).

## 5. Which shell made the search easier, and why

On this ticket, bash on Linux made diagnosing the fault easier. Its error messages clearly separated a missing route ("Network is unreachable") from a name-resolution failure ("Temporary failure in name resolution"), ip route immediately showed that the default route was absent along with its source (proto static), and the permanent configuration lived in one readable YAML file. In CMD, ipconfig /all helpfully gathered IP, gateway, and DNS details in one output, but the error wording was less specific and netsh syntax is more verbose, requiring a targeted nslookup against 8.8.8.8 to narrow down the DNS configuration fault.

## Files

- [transcript-linux.md](transcript-linux.md), [transcript-windows.md](transcript-windows.md): four-column diagnostic tables including dead ends
- [explanation.md](explanation.md): three-sentence non-technical explanation for Madina
- evidence/: screenshots referenced in the transcripts
