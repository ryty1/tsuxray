// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

package relay

import (
	"net"
	"net/netip"
	"testing"

	"github.com/AFK-in-RL/tsubasa/crypto"
)

func TestServerPortsFallbackOrder(t *testing.T) {
	server := &net.UDPAddr{IP: net.IPv4(192, 0, 2, 10), Port: 15300}
	cfg := Config{
		PSK:   crypto.DerivePSK("test key for ordered server-ports"),
		Look:  "quic",
		Ports: []uint16{443, 8443},
	}
	c := newClient(nil, []*net.UDPAddr{server}, cfg, 0)

	// Default: port 443, one port at a time.
	if got := c.dialAddr(server); got.Port != 443 {
		t.Fatalf("default dial port = %d, want 443", got.Port)
	}
	if p, ok := c.activePortPlace(server); !ok || p != netip.MustParseAddrPort("192.0.2.10:443") {
		t.Fatalf("activePortPlace = %v, %v; want 192.0.2.10:443, true", p, ok)
	}
	if other := c.beside(server, netip.MustParseAddrPort("192.0.2.10:443")); other.IsValid() {
		t.Fatalf("beside returned %v; server-ports must not be probed in parallel", other)
	}
	c.doubting.Store(server)
	if other := c.beside(server, netip.MustParseAddrPort("192.0.2.10:443")); other.IsValid() {
		t.Fatalf("beside during doubt returned %v; server-ports must not be probed in parallel", other)
	}
	c.doubting.Store(nil)

	// 443 failed: next handshake falls back to 8443.
	first := &net.UDPAddr{IP: server.IP, Port: 443}
	if next := c.dialFailed(server, first); next != netip.MustParseAddrPort("192.0.2.10:8443") {
		t.Fatalf("dialFailed after 443 = %v, want 192.0.2.10:8443", next)
	}
	if got := c.dialAddr(server); got.Port != 8443 {
		t.Fatalf("dial port after 443 failure = %d, want 8443", got.Port)
	}
	if p, ok := c.activePortPlace(server); !ok || p.Port() != 8443 {
		t.Fatalf("activePortPlace after 443 failure = %v, %v; want port 8443", p, ok)
	}

	// A successful session on 8443 keeps the active port there.
	c.dialOn(server, netip.MustParseAddrPort("192.0.2.10:8443"))
	if got := c.dialAddr(server); got.Port != 8443 {
		t.Fatalf("dial port after success on 8443 = %d, want 8443", got.Port)
	}

	// A failed handshake on 8443 wraps back to 443.
	second := &net.UDPAddr{IP: server.IP, Port: 8443}
	if next := c.dialFailed(server, second); next != netip.MustParseAddrPort("192.0.2.10:443") {
		t.Fatalf("dialFailed after 8443 = %v, want 192.0.2.10:443", next)
	}
}

func TestNoServerPortsKeepsNodePort(t *testing.T) {
	server := &net.UDPAddr{IP: net.IPv4(192, 0, 2, 11), Port: 15300}
	cfg := Config{
		PSK:  crypto.DerivePSK("test key for default port"),
		Look: "quic",
	}
	c := newClient(nil, []*net.UDPAddr{server}, cfg, 0)
	if got := c.dialAddr(server); got.Port != 15300 {
		t.Fatalf("dial port without server-ports = %d, want node port 15300", got.Port)
	}
	if p, ok := c.activePortPlace(server); ok {
		t.Fatalf("activePortPlace = %v, true without server-ports; want false", p)
	}
}
