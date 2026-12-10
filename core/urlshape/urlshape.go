// Package urlshape checks host-shaped web addresses for catalog values.
// It does not fetch or resolve the address.
package urlshape

import (
	"errors"
	"net"
	"net/url"
	"strings"
)

// ErrInvalid is a malformed or disallowed address (no host, bad scheme, spaces).
var ErrInvalid = errors.New("urlshape: invalid")

// Validate accepts http/https with a host, or a scheme-less host
// (www.url.com). Scheme-less values are checked as https:// plus the typed
// string. file, javascript, spaces, and strings with no host fail.
func Validate(s string) error {
	_, err := Canonical(s)
	return err
}

// Canonical returns the form used for catalog storage: the typed address,
// trimmed, with its scheme and host lower-cased. The path, query, fragment
// and user info keep the case they were typed in, since a server may read
// them case-sensitively (a Drive file id).
func Canonical(s string) (string, error) {
	typed, err := parse(s)
	if err != nil {
		return "", err
	}
	return foldSchemeAndHost(typed), nil
}

// foldSchemeAndHost lower-cases the scheme and the host:port of an address
// parse accepted, which is either scheme://authority… or a scheme-less
// authority…; user info before an @ keeps its case.
func foldSchemeAndHost(typed string) string {
	prefix, rest := "", typed
	if i := strings.Index(typed, "://"); i >= 0 && hasScheme(typed) {
		prefix, rest = strings.ToLower(typed[:i+3]), typed[i+3:]
	}
	end := len(rest)
	if i := strings.IndexAny(rest, "/?#"); i >= 0 {
		end = i
	}
	authority := rest[:end]
	hostStart := strings.LastIndex(authority, "@") + 1
	return prefix + authority[:hostStart] + strings.ToLower(authority[hostStart:]) + rest[end:]
}

// openHref returns a browser-ready href. Scheme-less input gets an https://
// prefix. The href is Canonical's form, so it matches the stored value.
func openHref(s string) (string, error) {
	canon, err := Canonical(s)
	if err != nil {
		return "", err
	}
	if !hasScheme(canon) {
		return "https://" + canon, nil
	}
	return canon, nil
}

// Href is the browser-ready href for an address, or "" when it is not a web
// address. It is the one rule for a link to open: a stored metadata value's
// link and a link found in a document the app did not write.
func Href(s string) string {
	href, err := openHref(s)
	if err != nil {
		return ""
	}
	return href
}

func parse(s string) (string, error) {
	typed := strings.TrimSpace(s)
	if typed == "" || strings.ContainsAny(typed, " \t\n\r") {
		return "", ErrInvalid
	}
	if u, err := url.Parse(typed); err == nil && u.Scheme != "" {
		if err := checkHTTP(u); err != nil {
			return "", err
		}
		return typed, nil
	}
	u, err := url.Parse("https://" + typed)
	if err != nil {
		return "", ErrInvalid
	}
	if err := checkHTTP(u); err != nil {
		return "", err
	}
	return typed, nil
}

func checkHTTP(u *url.URL) error {
	scheme := strings.ToLower(u.Scheme)
	if scheme != "http" && scheme != "https" {
		return ErrInvalid
	}
	if !hostShaped(u.Hostname()) {
		return ErrInvalid
	}
	return nil
}

// hostShaped accepts an IP or a dotted name (www.url.com). A single label
// (jakerobins, localhost) is not enough — url.Parse treats those as hosts.
func hostShaped(host string) bool {
	if host == "" {
		return false
	}
	if ip := net.ParseIP(host); ip != nil {
		return true
	}
	labels := strings.Split(host, ".")
	if len(labels) < 2 {
		return false
	}
	for _, label := range labels {
		if label == "" {
			return false
		}
	}
	return true
}

func hasScheme(s string) bool {
	u, err := url.Parse(strings.TrimSpace(s))
	return err == nil && u.Scheme != ""
}
