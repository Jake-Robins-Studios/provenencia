package handlers

import (
	"fmt"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/urlshape"
	"google.golang.org/protobuf/proto"
)

// GetOpenHref answers the browser-ready form of a link found in a document, or
// an empty href when it is not a web address. It reads no catalog.
func GetOpenHref(in []byte) ([]byte, error) {
	var req engine.GetOpenHrefRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, fmt.Errorf("get_open_href: unmarshal: %w", err)
	}
	return proto.Marshal(&engine.GetOpenHrefResponse{Href: urlshape.Href(req.GetAddress())})
}
