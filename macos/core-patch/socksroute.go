package yamabiko

import (
	"context"
	"fmt"
	"log"
	"net"
	"net/netip"
	"strings"

	"github.com/AFK-in-RL/tsubasa/conf"
	"github.com/AFK-in-RL/yamabiko/internal/names"
)

type socksAddrRule struct {
	pfx     netip.Prefix
	verdict names.Verdict
	text    string
}

// socksRoute classifies SOCKS/HTTP proxy targets using route.rules,
// route.direct and route.domestic, which upstream 313.33's socks mode ignores.
type socksRoute struct {
	rules      *names.Rules
	addrRules  []socksAddrRule
	directNets []netip.Prefix
	verbose    bool
}

func newSocksRoute(doc *conf.Doc, cfgPath string) (*socksRoute, error) {
	nr, err := nameRules(doc, cfgPath)
	if err != nil {
		return nil, err
	}
	r := &socksRoute{rules: nr, verbose: doc.Bool("verbose", false)}
	addrRaw, _ := splitRules(doc.Strs("route.rules"))
	for _, line := range addrRaw {
		parts := strings.SplitN(line, ",", 3)
		if len(parts) != 3 {
			continue
		}
		kind := strings.ToLower(strings.TrimSpace(parts[0]))
		if kind != "cidr" && kind != "ip-cidr" && kind != "ip" {
			continue
		}
		pfx, err := netip.ParsePrefix(strings.TrimSpace(parts[1]))
		if err != nil {
			continue
		}
		v, ok := names.ParseVerdict(parts[2])
		if !ok {
			v = names.Proxy // a lane in socks mode goes by the one exit
		}
		r.addrRules = append(r.addrRules, socksAddrRule{pfx: pfx.Masked(), verdict: v, text: line})
	}
	addPrefix := func(s string) {
		s = strings.TrimSpace(s)
		if p, err := netip.ParsePrefix(s); err == nil {
			r.directNets = append(r.directNets, p.Masked())
		} else if a, err := netip.ParseAddr(s); err == nil {
			r.directNets = append(r.directNets, netip.PrefixFrom(a, a.BitLen()))
		}
	}
	if home, _ := domesticOf(doc); home != "" && home != domesticNone {
		for _, s := range domesticCIDRs(doc) {
			addPrefix(s)
		}
	}
	for _, s := range doc.Strs("route.direct") {
		addPrefix(s)
	}
	return r, nil
}

func (r *socksRoute) count() (nameRules, addrRules, directNets int) {
	return r.rules.Len(), len(r.addrRules), len(r.directNets)
}

func (r *socksRoute) decide(network, addr string) (names.Verdict, string) {
	host, _, err := net.SplitHostPort(addr)
	if err != nil {
		host = addr
	}
	host = strings.Trim(host, "[]")
	if ip, err := netip.ParseAddr(host); err == nil {
		ip = ip.Unmap()
		bestBits := -1
		verdict := names.None
		text := ""
		for _, ar := range r.addrRules {
			if ar.pfx.Contains(ip) && ar.pfx.Bits() > bestBits {
				bestBits, verdict, text = ar.pfx.Bits(), ar.verdict, ar.text
			}
		}
		if verdict != names.None {
			return verdict, text
		}
		for _, p := range r.directNets {
			if p.Contains(ip) {
				return names.Direct, "route.direct/domestic"
			}
		}
		return names.Proxy, "default"
	}
	if v, rule := r.rules.Match(host); v != names.None {
		return v, rule.Text
	}
	return names.Proxy, "default"
}

func (r *socksRoute) dial(ctx context.Context, network, addr string, via func(context.Context, string, string) (net.Conn, error)) (net.Conn, error) {
	v, why := r.decide(network, addr)
	if r.verbose {
		log.Printf("yamabiko: socks route %s -> %s (%s)", addr, v, why)
	}
	switch v {
	case names.Direct:
		return (&net.Dialer{}).DialContext(ctx, network, addr)
	case names.Block:
		return nil, fmt.Errorf("blocked by rule: %s", why)
	default:
		return via(ctx, network, addr)
	}
}
