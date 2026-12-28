package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"
	"syscall"
	"time"
)

type fixResult struct {
	Changed bool
	Message string
}

var nameRuleKinds = map[string]bool{
	"domain":         true,
	"full":           true,
	"suffix":         true,
	"domain-suffix":  true,
	"keyword":        true,
	"domain-keyword": true,
	"list":           true,
}

func isNameRule(s string) bool {
	kind, _, _ := strings.Cut(strings.TrimSpace(s), ",")
	return nameRuleKinds[strings.ToLower(strings.TrimSpace(kind))]
}

// parseTomlStringArray reads a TOML array of strings starting at lines[startLine][startCol].
// It returns the values and the line index where the array's closing ']' sits.
func parseTomlStringArray(lines []string, startLine, startCol int) ([]string, int, bool) {
	var out []string
	li, ci := startLine, startCol
	started := false
	depth := 0
	for li < len(lines) {
		line := lines[li]
		if ci > len(line) {
			ci = len(line)
		}
		for ci < len(line) {
			c := line[ci]
			if c == '#' {
				break
			}
			if !started {
				if c == ' ' || c == '\t' || c == '\r' {
					ci++
					continue
				}
				if c != '[' {
					return nil, 0, false
				}
				started = true
				depth = 1
				ci++
				continue
			}
			if c == ' ' || c == '\t' || c == '\r' || c == ',' {
				ci++
				continue
			}
			if c == ']' {
				depth--
				if depth == 0 {
					return out, li, true
				}
				ci++
				continue
			}
			if c == '"' || c == '\'' {
				quote := c
				ci++
				var sb strings.Builder
				closed := false
				for ci < len(line) {
					ch := line[ci]
					if quote == '"' && ch == '\\' && ci+1 < len(line) {
						ci++
						switch line[ci] {
						case 'n':
							sb.WriteByte('\n')
						case 't':
							sb.WriteByte('\t')
						case 'r':
							sb.WriteByte('\r')
						case '"':
							sb.WriteByte('"')
						case '\\':
							sb.WriteByte('\\')
						default:
							sb.WriteByte(line[ci])
						}
						ci++
						continue
					}
					if ch == quote {
						ci++
						closed = true
						break
					}
					sb.WriteByte(ch)
					ci++
				}
				if !closed {
					return nil, 0, false
				}
				out = append(out, sb.String())
				continue
			}
			// Unknown token (bare word): skip to the next separator.
			for ci < len(line) && line[ci] != ',' && line[ci] != ']' && line[ci] != '#' {
				ci++
			}
		}
		li++
		ci = 0
	}
	return nil, 0, false
}

// fixMacConfig removes settings yamabiko refuses on macOS (routing by
// application: [apps] enabled = true, and address rules in route.rules such
// as cidr,...). The original file is backed up; ownership and mode are kept
// when run as root (the launcher runs it through the administrator prompt).
func fixMacConfig(path string) (fixResult, error) {
	info, err := os.Stat(path)
	if err != nil {
		return fixResult{}, err
	}
	b, err := os.ReadFile(path)
	if err != nil {
		return fixResult{}, err
	}
	orig := b
	lines := strings.Split(string(b), "\n")
	section := ""
	changed := false
	var removed []string
	appsChanged := false

	for i := 0; i < len(lines); i++ {
		trim := strings.TrimSpace(lines[i])
		if trim == "" || strings.HasPrefix(trim, "#") {
			continue
		}
		if strings.HasPrefix(trim, "[") {
			sec := strings.TrimSpace(strings.Trim(trim, "[]"))
			if k := strings.Index(sec, "#"); k >= 0 {
				sec = strings.TrimSpace(sec[:k])
			}
			section = sec
			continue
		}
		eq := strings.Index(trim, "=")
		if eq < 0 {
			continue
		}
		key := strings.TrimSpace(trim[:eq])
		fullKey := key
		if section != "" {
			fullKey = section + "." + key
		}

		if fullKey == "route.rules" {
			lineEq := strings.Index(lines[i], "=")
			if lineEq < 0 {
				continue
			}
			vals, endLine, ok := parseTomlStringArray(lines, i, lineEq+1)
			if !ok {
				continue
			}
			var kept []string
			var dropped []string
			for _, v := range vals {
				if isNameRule(v) {
					kept = append(kept, v)
				} else {
					dropped = append(dropped, v)
				}
			}
			if len(dropped) == 0 {
				if endLine > i {
					i = endLine
				}
				continue
			}
			removed = append(removed, dropped...)
			indent := lines[i][:len(lines[i])-len(strings.TrimLeft(lines[i], " \t"))]
			quoted := make([]string, len(kept))
			for j, v := range kept {
				quoted[j] = strconv.Quote(v)
			}
			newLine := indent + key + " = [" + strings.Join(quoted, ", ") + "]"
			if c := trailingComment(lines[endLine]); c != "" && len(kept) > 0 {
				newLine += "  " + c
			}
			newLines := make([]string, 0, len(lines)-(endLine-i))
			newLines = append(newLines, lines[:i]...)
			newLines = append(newLines, newLine)
			newLines = append(newLines, lines[endLine+1:]...)
			lines = newLines
			changed = true
			continue
		}

		if fullKey == "apps.enabled" {
			val := strings.TrimSpace(trim[eq+1:])
			if k := strings.Index(val, "#"); k >= 0 {
				val = strings.TrimSpace(val[:k])
			}
			if strings.EqualFold(val, "true") {
				indent := lines[i][:len(lines[i])-len(strings.TrimLeft(lines[i], " \t"))]
				comment := trailingComment(lines[i])
				newLine := indent + key + " = false"
				if comment != "" {
					newLine += "  " + comment
				}
				lines[i] = newLine
				changed = true
				appsChanged = true
			}
		}
	}

	if !changed {
		return fixResult{Changed: false}, nil
	}
	out := strings.Join(lines, "\n")
	var notes []string
	if appsChanged {
		notes = append(notes, "[apps] enabled: true → false（macOS 不支持按应用路由）")
	}
	if len(removed) > 0 {
		notes = append(notes, fmt.Sprintf("从 route.rules 移除了 %d 条 macOS 不支持的地址规则：%s（仅保留域名规则；route.direct / route.china-direct 仍可直连地址段）",
			len(removed), strings.Join(removed, "；")))
	}

	bak := fmt.Sprintf("%s.bak-%s", path, time.Now().Format("20060102-150405"))
	if err := os.WriteFile(bak, orig, 0o600); err != nil {
		return fixResult{}, fmt.Errorf("write backup: %w", err)
	}
	if os.Geteuid() == 0 {
		if st, ok := info.Sys().(*syscall.Stat_t); ok {
			_ = os.Chown(bak, int(st.Uid), int(st.Gid))
		}
	}
	notes = append(notes, "原配置已备份到 "+bak)

	tmp := path + ".tmp-macfix"
	if err := os.WriteFile(tmp, []byte(out), info.Mode().Perm()); err != nil {
		return fixResult{}, err
	}
	if os.Geteuid() == 0 {
		if st, ok := info.Sys().(*syscall.Stat_t); ok {
			_ = os.Chown(tmp, int(st.Uid), int(st.Gid))
		}
	}
	_ = os.Chmod(tmp, info.Mode().Perm())
	if err := os.Rename(tmp, path); err != nil {
		_ = os.Remove(tmp)
		return fixResult{}, err
	}
	return fixResult{
		Changed: true,
		Message: "已自动调整 macOS 不兼容的配置：\n• " + strings.Join(notes, "\n• "),
	}, nil
}

func trailingComment(line string) string {
	inStr := false
	var q byte
	for i := 0; i < len(line); i++ {
		c := line[i]
		if inStr {
			if q == '"' && c == '\\' {
				i++
				continue
			}
			if c == q {
				inStr = false
			}
			continue
		}
		if c == '"' || c == '\'' {
			inStr = true
			q = c
			continue
		}
		if c == '#' {
			return strings.TrimSpace(line[i:])
		}
	}
	return ""
}
