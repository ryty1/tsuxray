# yamabiko 313.33 macOS core patch: SOCKS/HTTP split routing

Upstream yamabiko 313.33's local-proxy (`socks-listen`) mode ignores
`route.rules`, `route.direct` and `route.domestic`: every proxied target goes
to the single exit. This patch makes the SOCKS5/HTTP dialer apply the same
name/address/direct rules as TUN mode.

Apply to a clean `github.com/AFK-in-RL/yamabiko` v313.33 checkout:

```bash
cp core-patch/socksroute.go internal/yamabiko/socksroute.go
patch -p0 internal/yamabiko/socksmode.go < core-patch/socksmode.patch
go build -trimpath -ldflags '-s -w -X github.com/AFK-in-RL/tsubasa/version.Version=313.33' -o yamabiko ./cmd/yamabiko
```

TUN mode is untouched (the patch only hooks `runSocks` in `socksmode.go`).
