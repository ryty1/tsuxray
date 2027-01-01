// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

package relay

import (
	"bytes"
	"context"
	"net"
	"sync/atomic"
	"testing"
	"time"

	"github.com/AFK-in-RL/tsubasa/crypto"
	"github.com/AFK-in-RL/tsubasa/sizing"
)

// TestServerPortsFallsBackToSecondPort checks that an ordered server-ports list
// uses the first port by default and automatically falls back to the next port
// (8443 in the real config) when the first one does not answer.
func TestServerPortsFallsBackToSecondPort(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	closed, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	firstPort := uint16(closed.LocalAddr().(*net.UDPAddr).Port)
	_ = closed.Close() // first port: nobody answers, as if 443 were blocked

	cfg := Config{
		PSK:     crypto.DerivePSK("integration test pre-shared key, long"),
		Win:     sizing.Window{Lo: 312, Hi: 532},
		MaxWire: 1452,
		Policy:  sizing.Auto,
		Idle:    30 * time.Second,
	}
	upstream := startEcho(ctx, t)
	srvConn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer srvConn.Close()
	go NewServer(srvConn, upstream, cfg).Run(ctx)
	secondPort := uint16(srvConn.LocalAddr().(*net.UDPAddr).Port)

	cfg.Ports = []uint16{firstPort, secondPort}
	server := &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1), Port: int(firstPort)}
	localConn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer localConn.Close()
	cli := NewClient(localConn, server, cfg, 0)
	started := make(chan error, 1)
	go func() { started <- cli.Start(ctx) }()
	select {
	case err := <-started:
		if err != nil {
			t.Fatalf("client start: %v", err)
		}
	case <-time.After(12 * time.Second):
		t.Fatal("client did not fall back to the second server port")
	}

	app, err := net.DialUDP("udp", nil, localConn.LocalAddr().(*net.UDPAddr))
	if err != nil {
		t.Fatal(err)
	}
	defer app.Close()
	msg := []byte("fallback to the next server port works")
	if _, err := app.Write(msg); err != nil {
		t.Fatal(err)
	}
	_ = app.SetReadDeadline(time.Now().Add(3 * time.Second))
	got := make([]byte, 1024)
	n, err := app.Read(got)
	if err != nil {
		t.Fatalf("read after fallback: %v", err)
	}
	if !bytes.Equal(got[:n], msg) {
		t.Fatalf("echo mismatch: got %q, want %q", got[:n], msg)
	}

	// The dial plan must now remember the port that answered.
	if got := cli.dialAddr(server); int(got.Port) != int(secondPort) {
		t.Fatalf("active port after fallback = %d, want %d", got.Port, secondPort)
	}
}

// TestServerPortsUsesOnlyFirstWhileItWorks checks that the second configured
// port is not used in parallel with the first while the first is answering.
func TestServerPortsUsesOnlyFirstWhileItWorks(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	cfg := Config{
		PSK:     crypto.DerivePSK("integration test pre-shared key, long"),
		Win:     sizing.Window{Lo: 312, Hi: 532},
		MaxWire: 1452,
		Policy:  sizing.Auto,
		Idle:    30 * time.Second,
	}
	upstream := startEcho(ctx, t)
	srvConn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer srvConn.Close()
	go NewServer(srvConn, upstream, cfg).Run(ctx)
	firstPort := uint16(srvConn.LocalAddr().(*net.UDPAddr).Port)

	second, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer second.Close()
	secondPort := uint16(second.LocalAddr().(*net.UDPAddr).Port)
	var secondSeen atomic.Int64
	go func() {
		buf := make([]byte, 2048)
		for {
			_ = second.SetReadDeadline(time.Now().Add(200 * time.Millisecond))
			if _, _, err := second.ReadFromUDP(buf); err != nil {
				if ctx.Err() != nil {
					return
				}
				continue
			}
			secondSeen.Add(1)
		}
	}()

	cfg.Ports = []uint16{firstPort, secondPort}
	server := &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1), Port: int(firstPort)}
	localConn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer localConn.Close()
	cli := NewClient(localConn, server, cfg, 0)
	if err := cli.Start(ctx); err != nil {
		t.Fatalf("client start: %v", err)
	}
	app, err := net.DialUDP("udp", nil, localConn.LocalAddr().(*net.UDPAddr))
	if err != nil {
		t.Fatal(err)
	}
	defer app.Close()
	if _, err := app.Write([]byte("first port only")); err != nil {
		t.Fatal(err)
	}
	_ = app.SetReadDeadline(time.Now().Add(3 * time.Second))
	if _, err := app.Read(make([]byte, 1024)); err != nil {
		t.Fatalf("echo via first port: %v", err)
	}
	time.Sleep(400 * time.Millisecond)
	if n := secondSeen.Load(); n != 0 {
		t.Fatalf("second port received %d packets while the first port was working; want 0", n)
	}
	if got := cli.dialAddr(server); int(got.Port) != int(firstPort) {
		t.Fatalf("active port = %d, want first port %d", got.Port, firstPort)
	}
}
