package main

import (
	"strings"
	"testing"
)

func TestServerPortsLookOnly(t *testing.T) {
	// look=quic + no server-ports -> default [443, 8443], written as TOML array.
	f, err := fieldsFromTOML([]byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?look=quic&hello=browser#n\"]\nlook = \"quic\"\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f.ServerPorts) != 2 || f.ServerPorts[0] != 443 || f.ServerPorts[1] != 8443 {
		t.Fatalf("default server-ports = %#v", f.ServerPorts)
	}
	out := composeTOML(f, "")
	if !strings.Contains(out, "server-ports = [443, 8443]\n") {
		t.Fatalf("written config missing array:\n%s", out)
	}

	// look off, no sni -> no server-ports at all.
	f2, err := fieldsFromTOML([]byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?transport=faketcp#n\"]\ntransport = \"faketcp\"\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f2.ServerPorts) != 0 {
		t.Fatalf("look-off server-ports = %#v", f2.ServerPorts)
	}
	out2 := composeTOML(f2, "")
	if strings.Contains(out2, "server-ports") {
		t.Fatalf("look-off config must not write server-ports:\n%s", out2)
	}

	// look off with stale server-ports in the form -> normalized away on save.
	f3 := rawFields{Look: "none", ServerPorts: []uint16{443, 8443}}
	normalizeServerPorts(&f3)
	if len(f3.ServerPorts) != 0 {
		t.Fatalf("look-off normalize kept server-ports = %#v", f3.ServerPorts)
	}

	// custom sni in a node (look off at top level) -> active.
	f4, err := fieldsFromTOML([]byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?look=quic&sni=a.example.org#n\"]\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f4.ServerPorts) != 2 {
		t.Fatalf("sni node server-ports = %#v", f4.ServerPorts)
	}
}
