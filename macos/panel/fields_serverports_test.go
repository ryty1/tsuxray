package main

import (
	"strings"
	"testing"
)

func TestServerPortsRoundTrip(t *testing.T) {
	in := []byte("nodes = [\"tsubasa://pw@1.2.3.4:15300?look=quic#n\"]\nlook = \"quic\"\nserver-ports = [443, 8443]\n")
	f, err := fieldsFromTOML(in)
	if err != nil {
		t.Fatal(err)
	}
	if len(f.ServerPorts) != 2 || f.ServerPorts[0] != 443 || f.ServerPorts[1] != 8443 {
		t.Fatalf("parsed server-ports = %#v", f.ServerPorts)
	}
	out := composeTOML(f, "")
	if !strings.Contains(out, "server-ports = [443, 8443]\n") {
		t.Fatalf("written config missing array:\n%s", out)
	}
	// Default when missing.
	f2, err := fieldsFromTOML([]byte("nodes = []\nlook = \"quic\"\n"))
	if err != nil {
		t.Fatal(err)
	}
	if len(f2.ServerPorts) != 2 || f2.ServerPorts[0] != 443 || f2.ServerPorts[1] != 8443 {
		t.Fatalf("default server-ports = %#v", f2.ServerPorts)
	}
}
