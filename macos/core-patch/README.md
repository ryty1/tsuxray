# yamabiko 314.72 macOS core patch: SOCKS/HTTP split routing + multi-node lanes

Upstream yamabiko 313.33-314.72's local-proxy (`socks-listen`) mode ignores
`route.rules`, `route.direct`, `route.domestic` and does not support `nodes` /
`[lanes]` at all (only one legacy exit). This patch makes the SOCKS5/HTTP
proxy apply the same name/address/direct rules as TUN mode and run one relay
client per node used by the default lane or a policy lane:

- `route.rules` name/address rules and `[lanes]` targets: a node name -> that
  node's client, `direct` -> local direct dial, `block`/`reject` -> refuse,
  `proxy` or empty -> active/default node; unknown lane targets are refused.
- `route.direct` + `route.domestic` CIDRs -> direct.
- Each used node gets its own relay client, originator netstack (UDP/fallback)
  and stream dialer; the active node starts synchronously, lane-only nodes
  start in the background (a lane whose exit has not answered is refused, as
  TUN mode closes it).
- Control plane (`/status`, `/quit`, `/config`, ...) keeps working through a
  small pool transport; TUN mode is untouched except lane targets set to `direct`/`block`/`reject`/`proxy`: upstream TUN lanes only accept node names and closed such lanes, so the patch rewrites rules naming those lanes to the same direct/block/proxy verdicts (and skips them as clients) in TUN mode too.

Apply to a clean `github.com/AFK-in-RL/yamabiko` v314.72 checkout:

```bash
patch -p1 < core.patch
go build -trimpath -ldflags '-s -w -X github.com/AFK-in-RL/tsubasa/version.Version=314.72' -o yamabiko ./cmd/yamabiko
```

`core.patch` touches only `internal/yamabiko` (socksmode.go, configvalidate.go,
lanes.go, control.go, configvalidate_test.go and new socksroute.go/socksnodes.go + tests).
It also lets `/nodes` probe `transport=faketcp-auto&look=quic` nodes over UDP
(they are UDP-first), so the panel shows RTT/valid for every node in both modes.


## tsubasa 314.72 relay local patch

`tsubasa-relay-local.patch` applies to a clean `github.com/AFK-in-RL/tsubasa`
v314.72 checkout (`patch -p1` from its root). It carries the vendored relay/link
local stability changes used by both iOS and macOS:

- idle collapse / per-path relay replacement / path hard cap (explore.go)
- wake stats (tend.go/wakestats.go)
- silent threshold 1.5s (relay.go)
- dropPath (multiwire.go)
- probeIdle/ClosePath recycle (link/paths.go)

`server-ports` is left with upstream 314.72 semantics: it is an independent UDP
port restriction (all listed ports are used; unrelated to look/SNI); faketcp uses
the node's original port. Build 47/build 97 removed the earlier local ordered
fallback experiment and tests.
