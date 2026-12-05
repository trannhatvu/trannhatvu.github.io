---
title: "Windscribe VPN on Proxmox LXC: Complete installation checklist"
description: "Run qBittorrent through Windscribe on a Proxmox LXC with a persistent nftables kill switch and working LAN access."
date: 2026-12-06
lang: en
kind: tutorial
tags: ["Proxmox", "VPN", "Networking"]
draft: false
starter: false
---

This guide configures qBittorrent inside an unprivileged Debian 13 LXC container
on Proxmox VE. It uses Windscribe's WireGuard configuration and nftables to
prevent direct internet access when the VPN disconnects while preserving access
to the local network.

The checklist assumes that you control the Proxmox host, can replace the
example IP addresses with your LAN values, and have a Windscribe WireGuard
configuration available.

## 1. Install qBittorrent with Community Scripts

Use the [qBittorrent | Community Scripts](https://community-scripts.org/scripts/qbittorrent)
installer on the Proxmox host.

From the Proxmox shell:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/qbittorrent.sh)"
```

Example environment:

| Setting | Value |
|---|---|
| Container ID | `102` |
| LAN interface | `eth0` |
| Container IP | `192.168.1.109` |
| LAN subnet | `192.168.1.0/24` |
| Gateway | `192.168.1.254` |
| Web UI port | `8090` |

Read the generated qBittorrent credentials from the Proxmox host:

```bash
pct exec 102 -- cat /root/qbittorrent.creds
```

Verify the container's network from the Proxmox host:

```bash
pct exec 102 -- ip -br addr
pct exec 102 -- ip route
```

Open `http://192.168.1.109:8090` in a browser on the LAN, replace the example
IP with the container IP, and sign in with the generated credentials.

## 2. Install Required Packages

Inside the container as root:

```bash
apt update
apt install -y wireguard-tools openresolv nftables curl
```

`wg-quick` uses `resolvconf` when the configuration contains a DNS setting. Without it, VPN startup may fail.

## 3. Generate WireGuard Configuration

Generate a WireGuard configuration from your VPN provider.

For Windscribe, use the official [WireGuard configuration generator](https://windscribe.com/features/config-generators) available to eligible paid accounts.

Save the configuration as:

```text
/etc/wireguard/wg0.conf
```

Set permissions:

```bash
chmod 600 /etc/wireguard/wg0.conf
```

Example configuration:

```ini
[Interface]
PrivateKey = YOUR_PRIVATE_KEY
Address = YOUR_VPN_ADDRESS
DNS = 10.255.255.2
MTU = 1280
FwMark = 0xca6c

[Peer]
PublicKey = SERVER_PUBLIC_KEY
PresharedKey = YOUR_PRESHARED_KEY
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = YOUR_VPN_HOSTNAME:443
```

The MTU and fwmark values above are from the tested environment. They are not universal defaults.

## 4. Verify DNS Before Starting VPN

Check the resolver:

```bash
cat /etc/resolv.conf
```

Test the VPN endpoint hostname:

```bash
getent ahostsv4 YOUR_VPN_HOSTNAME
```

WireGuard must resolve the endpoint hostname before connecting.

A strict firewall may block DNS queries outside the VPN.

For a homelab, a local DNS resolver such as AdGuard Home can provide DNS bootstrap, provided the firewall explicitly allows access to it.

Avoid allowing unrestricted external DNS traffic through the physical interface.

## 5. Start WireGuard Safely

First, check whether WireGuard is already running:

```bash
systemctl is-active wg-quick@wg0
ip link show wg0
```

If the interface does not exist and the service is inactive:

```bash
systemctl start wg-quick@wg0
```

If `wg0` already exists but systemd reports inactive, determine how it was started before changing its state.

Verify:

```bash
ip -br addr show wg0
wg show wg0
```

## 6. Verify Routing

```bash
ip -4 rule show
ip -4 route show table all
ip -4 route get 1.1.1.1
```

Expected behavior:

```text
1.1.1.1 dev wg0
```

The exact routing table number may differ.

Check WireGuard's packet mark:

```bash
wg show wg0 fwmark
```

Policy routing separates normal internet traffic from WireGuard's encrypted transport packets.

## 7. Test VPN Connectivity

Test ICMP:

```bash
ping -4 -c 3 1.1.1.1
```

Test HTTPS:

```bash
curl -4 -v --max-time 10 https://1.1.1.1
```

Check public IP:

```bash
curl -4 -fsS --interface wg0 --max-time 10 https://api.ipify.org
```

### If HTTPS fails but ping works

Check MTU:

```bash
ip link show wg0
```

Temporarily test:

```bash
ip link set dev wg0 mtu 1280
```

Repeat the HTTPS test.

If this fixes the problem, save the working MTU in `wg0.conf`.

MTU problems can affect TCP and TLS even when small ICMP packets work.

## 8. Prepare the Kill Switch

Before configuring the firewall, stop qBittorrent:

```bash
systemctl stop qbittorrent-nox
```

Check the current firewall:

```bash
nft list tables
```

Verify the WireGuard fwmark:

```bash
wg show wg0 fwmark
```

This guide assumes:

```text
0xca6c
```

If your WireGuard configuration uses a different mark, adjust the firewall accordingly.

## 9. Create the nftables Kill Switch

Create:

```text
/etc/nftables-vpn.conf
```

Use the following configuration:

```text
table inet vpn_killswitch {
}

flush table inet vpn_killswitch

table inet vpn_killswitch {
    chain output {
        type filter hook output priority 0; policy drop;

        # Loopback
        oifname "lo" accept

        # VPN traffic
        oifname "wg0" accept

        # Local network
        oifname "eth0" ip daddr 192.168.1.0/24 accept

        # WireGuard transport
        oifname "eth0" meta mark 0xca6c meta l4proto udp accept

        # DHCP
        oifname "eth0" meta nfproto ipv4 udp sport 68 udp dport 67 accept
    }
}
```

### Important notes

- The LAN rule permits access to the local subnet.
- The fwmark rule allows encrypted WireGuard transport without hardcoding the VPN endpoint IP.
- Other outbound traffic is blocked.
- The configuration assumes a trusted container.
- The LAN exception is intentionally broad.

### Why use `flush table`?

It allows the firewall rules to be replaced within a single nftables transaction.

This avoids accumulating duplicate rules and avoids a separate delete-and-recreate sequence.

Do not use `flush ruleset`, which can remove unrelated firewall rules.

## 10. Validate and Apply Firewall

Check syntax:

```bash
nft -c -f /etc/nftables-vpn.conf
```

If no errors occur:

```bash
nft -f /etc/nftables-vpn.conf
```

Verify:

```bash
nft list table inet vpn_killswitch
```

Check VPN connectivity:

```bash
curl -4 -fsS --interface wg0 --max-time 10 https://api.ipify.org
```

- [ ] nftables syntax valid.
- [ ] Kill-switch table loaded.
- [ ] VPN connectivity preserved.

**Important:** Apply firewall changes from a session where you can recover access through the Proxmox console.

## 11. Test the Kill Switch

Keep qBittorrent stopped.

Stop WireGuard:

```bash
systemctl stop wg-quick@wg0
```

Test IPv4:

```bash
curl -4 --max-time 5 https://api.ipify.org
```

Expected: connection fails.

Test IPv6:

```bash
curl -6 --max-time 5 https://api64.ipify.org
```

Expected: connection fails.

Test LAN:

```bash
ping -c 2 192.168.1.254
```

Expected: LAN works.

Restart WireGuard:

```bash
systemctl start wg-quick@wg0
```

Verify:

```bash
curl -4 -fsS --interface wg0 --max-time 10 https://api.ipify.org
```

- [ ] IPv4 blocked without VPN.
- [ ] IPv6 blocked without VPN.
- [ ] LAN remains accessible.
- [ ] VPN reconnects successfully.

These tests verify basic outbound blocking, not every possible leak scenario.

## 12. Enable WireGuard Autostart

```bash
systemctl enable wg-quick@wg0
```

Verify:

```bash
systemctl is-enabled wg-quick@wg0
```

Expected:

```text
enabled
```

WireGuard should start automatically after the container reboots.

## 13. Create a Persistent Kill-Switch Service

Create:

```text
/etc/systemd/system/vpn-killswitch.service
```

Content:

```ini
[Unit]
Description=VPN Kill Switch
DefaultDependencies=no
After=local-fs.target
Before=network-pre.target wg-quick@wg0.service qbittorrent-nox.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /etc/nftables-vpn.conf
ExecReload=/usr/sbin/nft -f /etc/nftables-vpn.conf

[Install]
WantedBy=sysinit.target
```

Apply:

```bash
systemctl daemon-reload
systemctl enable vpn-killswitch.service
```

Start:

```bash
systemctl start vpn-killswitch.service
```

Verify:

```bash
systemctl is-active vpn-killswitch.service
```

Expected:

```text
active
```

Manually applied firewall rules may disappear after a reboot.

The service restores the kill switch during startup.

## 14. Configure qBittorrent Dependencies

Create the override directory:

```bash
mkdir -p /etc/systemd/system/qbittorrent-nox.service.d
```

Create:

```text
/etc/systemd/system/qbittorrent-nox.service.d/vpn.conf
```

Content:

```ini
[Unit]
Requires=vpn-killswitch.service wg-quick@wg0.service
After=vpn-killswitch.service wg-quick@wg0.service
```

Apply:

```bash
systemctl daemon-reload
```

Verify:

```bash
systemctl show qbittorrent-nox.service -p Requires -p After
```

qBittorrent should not start before the firewall and VPN services.

However, systemd ordering does not guarantee that the remote VPN connection has completed a handshake.

## 15. Bind qBittorrent to WireGuard

Start qBittorrent:

```bash
systemctl start qbittorrent-nox
```

Open the Web UI.

Navigate to:

**Tools → Options → Advanced**

Set:

```text
Network Interface: wg0
Optional IP address to bind to: All addresses
```

Then:

**Tools → Options → Downloads**

Set:

```text
Default Save Path: /media/downloads
```

Verify storage:

```bash
findmnt /media
df -h /media/downloads
```

Binding qBittorrent to `wg0` prevents its peer traffic from automatically switching to the physical interface.

## 16. Verify After Reboot

From the Proxmox host:

```bash
pct reboot 102
```

After the container starts, check:

```bash
pct exec 102 -- systemctl is-active vpn-killswitch.service
pct exec 102 -- systemctl is-active wg-quick@wg0.service
pct exec 102 -- systemctl is-active qbittorrent-nox.service
```

Check WireGuard:

```bash
pct exec 102 -- wg show wg0
```

Check firewall:

```bash
pct exec 102 -- nft list table inet vpn_killswitch
```

Check public IP:

```bash
pct exec 102 -- curl -4 -fsS --interface wg0 --max-time 10 https://api.ipify.org
```

## Common Errors

| Error | Solution |
|---|---|
| `wg0 already exists` | Check service/interface state before starting |
| `resolvconf: command not found` | Install `openresolv` |
| WireGuard handshake works but HTTPS fails | Check MTU, routing and firewall |
| DNS fails after enabling firewall | Check DNS bootstrap |
| VPN endpoint changes IP | Use hostname and endpoint refresh strategy |
| qBittorrent Web UI inaccessible | Check LAN routing and firewall |
| Internet works without VPN | Fix kill-switch rules |
| VPN fails after reboot | Check systemd, endpoint DNS and logs |
