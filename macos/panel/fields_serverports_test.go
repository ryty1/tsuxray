package main

import (
	"strings"
	"testing"
)

func TestServerPortsIndependentOfLook(t *testing.T) {
	// Upstream semantics: server-ports is a generic UDP port restriction. It
	// must be preserved even when look/SNI is not configured.
	f, err := fieldsFromTOML([]byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?transport=faketcp#n\"]\nserver-ports = [443, 8443]\ntransport = \"faketcp\"\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f.ServerPorts) != 2 || f.ServerPorts[0] != 443 || f.ServerPorts[1] != 8443 {
		t.Fatalf("server-ports with look off = %#v", f.ServerPorts)
	}
	out := composeTOML(f, "")
	if !strings.Contains(out, "server-ports = [443, 8443]\n") {
		t.Fatalf("written config missing server-ports:\n%s", out)
	}

	// With look=quic but no server-ports configured, do not invent one:
	// server-ports is an explicit user choice, not a look/SNI side effect.
	f2, err := fieldsFromTOML([]byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?look=quic&hello=browser#n\"]\nlook = \"quic\"\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f2.ServerPorts) != 0 {
		t.Fatalf("unexpected auto server-ports = %#v", f2.ServerPorts)
	}
	if out2 := composeTOML(f2, ""); strings.Contains(out2, "server-ports") {
		t.Fatalf("config must not auto-write server-ports:\n%s", out2)
	}

	// Custom ports are kept as given.
	f3 := rawFields{Look: "none", ServerPorts: []uint16{8443, 9443}}
	out3 := composeTOML(f3, "")
	if !strings.Contains(out3, "server-ports = [8443, 9443]\n") {
		t.Fatalf("custom server-ports not written:\n%s", out3)
	}
}
