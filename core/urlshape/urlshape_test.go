package urlshape

import (
	"errors"
	"testing"
)

func TestValidate(t *testing.T) {
	tests := []struct {
		name    string
		in      string
		wantErr bool
	}{
		{name: "https", in: "https://example.com"},
		{name: "mixed case", in: "HTTPS://Example.COM/Record"},
		{name: "http path", in: "http://example.com/record"},
		{name: "scheme-less www", in: "www.url.com"},
		{name: "scheme-less host path", in: "archives.norfolk.gov.uk/catalogue/PD28-47"},
		{name: "ipv4", in: "http://192.168.1.10/record"},
		{name: "blank", in: "  ", wantErr: true},
		{name: "spaces", in: "https://example.com/a b", wantErr: true},
		{name: "typo scheme", in: "htps://example.com", wantErr: true},
		{name: "file", in: "file:/tmp", wantErr: true},
		{name: "javascript", in: "javascript:alert(1)", wantErr: true},
		{name: "no host", in: "https://", wantErr: true},
		{name: "junk", in: "not a url", wantErr: true},
		{name: "single label", in: "jakerobins", wantErr: true},
		{name: "https single label", in: "https://jakerobins", wantErr: true},
		{name: "empty label", in: "jakerobins.", wantErr: true},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := Validate(tt.in)
			if tt.wantErr {
				if !errors.Is(err, ErrInvalid) {
					t.Fatalf("Validate(%q) = %v, want ErrInvalid", tt.in, err)
				}
				return
			}
			if err != nil {
				t.Fatalf("Validate(%q) = %v", tt.in, err)
			}
		})
	}
}

func TestOpenHref(t *testing.T) {
	href, err := OpenHref("www.url.com")
	if err != nil {
		t.Fatal(err)
	}
	if href != "https://www.url.com" {
		t.Fatalf("OpenHref = %q", href)
	}
	href, err = OpenHref("https://example.com")
	if err != nil {
		t.Fatal(err)
	}
	if href != "https://example.com" {
		t.Fatalf("OpenHref https = %q", href)
	}
	if _, err := OpenHref("file:/tmp"); !errors.Is(err, ErrInvalid) {
		t.Fatalf("OpenHref file = %v", err)
	}
	for _, s := range []string{
		"file:///System/Applications/Calculator.app",
		"smb://server.example.org/share",
		"vnc://host.example.org",
	} {
		if _, err := OpenHref(s); !errors.Is(err, ErrInvalid) {
			t.Fatalf("OpenHref(%q) = %v, want ErrInvalid", s, err)
		}
	}
	for in, want := range map[string]string{
		"HTTPS://Example.COM/Record":                        "https://example.com/Record",
		"https://drive.google.com/file/d/1AbCdEfGhIjK/view": "https://drive.google.com/file/d/1AbCdEfGhIjK/view",
		"Archives.Norfolk.gov.uk/Catalogue/PD28-47":         "https://archives.norfolk.gov.uk/Catalogue/PD28-47",
	} {
		href, err := OpenHref(in)
		if err != nil {
			t.Fatalf("OpenHref(%q) = %v", in, err)
		}
		if href != want {
			t.Fatalf("OpenHref(%q) = %q, want %q", in, href, want)
		}
	}
}

// TestCanonical holds the rule that only the scheme and the host are folded:
// a path, a query, a fragment or user info keeps the case it was typed in.
func TestCanonical(t *testing.T) {
	tests := []struct {
		name string
		in   string
		want string
	}{
		{name: "scheme and host fold, path keeps case", in: "HTTPS://Example.COM/Record", want: "https://example.com/Record"},
		{name: "drive file id keeps case", in: "https://drive.google.com/file/d/1AbCdEfGhIjK/view", want: "https://drive.google.com/file/d/1AbCdEfGhIjK/view"},
		{name: "query and fragment keep case", in: "https://Example.org/Search?Surname=McLeod#Top", want: "https://example.org/Search?Surname=McLeod#Top"},
		{name: "query with no path", in: "HTTP://Example.org?Id=AbC", want: "http://example.org?Id=AbC"},
		{name: "port", in: "https://Example.org:8443/A", want: "https://example.org:8443/A"},
		{name: "user info keeps case", in: "https://Ann@Example.org/A", want: "https://Ann@example.org/A"},
		{name: "scheme-less host", in: "WWW.URL.COM", want: "www.url.com"},
		{name: "scheme-less host and path", in: "Archives.Norfolk.gov.uk/Catalogue/PD28-47", want: "archives.norfolk.gov.uk/Catalogue/PD28-47"},
		{name: "surrounding space trimmed", in: "  https://Example.org/A  ", want: "https://example.org/A"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := Canonical(tt.in)
			if err != nil {
				t.Fatalf("Canonical(%q) = %v", tt.in, err)
			}
			if got != tt.want {
				t.Fatalf("Canonical(%q) = %q, want %q", tt.in, got, tt.want)
			}
		})
	}
}

func TestHref(t *testing.T) {
	tests := []struct{ name, in, want string }{
		{name: "mixed case", in: "HTTPS://Example.COM/Record", want: "https://example.com/Record"},
		{name: "scheme-less", in: "www.example.org", want: "https://www.example.org"},
		{name: "file", in: "file:///etc/hosts", want: ""},
		{name: "empty", in: "", want: ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := Href(tt.in); got != tt.want {
				t.Fatalf("Href(%q) = %q, want %q", tt.in, got, tt.want)
			}
		})
	}
}
