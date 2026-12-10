package handlers

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
)

func TestGetOpenHref(t *testing.T) {
	href := func(address, want string) rpcTest {
		return rpcTest{
			name:  address,
			req:   &engine.GetOpenHrefRequest{Address: address},
			want:  &engine.GetOpenHrefResponse{Href: want},
			exact: true,
		}
	}
	runRPC(t, GetOpenHref, []rpcTest{
		href("https://Example.COM/Record", "https://example.com/Record"),
		href("https://drive.google.com/file/d/1AbCdEf/view", "https://drive.google.com/file/d/1AbCdEf/view"),
		href("http://example.org", "http://example.org"),
		href("www.example.org", "https://www.example.org"),
		href("file:///Applications/Calculator.app", ""),
		href("javascript:alert(1)", ""),
		href("mailto:a@example.org", ""),
		href("x-apple-helpviewer:", ""),
		href("https://localhost/x", ""),
		href("", ""),
		{name: "rejects invalid protobuf", raw: []byte{0xff, 0xff, 0xff, 0xff}, wantErr: true},
	})
}
