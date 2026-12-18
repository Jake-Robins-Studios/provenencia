package effects

import "bytes"

// InputKey is one thing a row was composed from. Bridge "" is the handle ID's
// own values (an association's included). Otherwise Bridge is the bridge type
// key and Endpoint the endpoint Property key where ID sits: the links ID has at
// that end of that bridge. The key carries no bridge origin; only product
// bridges are recorded. Bridge "" with Endpoint "records" is the records of the
// association ID, which a reader whose result depends on them reads (see
// graphcache.RecordsKey).
type InputKey struct {
	ID               []byte
	Bridge, Endpoint string
}

// Key is a string that names the key and nothing else, for a map or a set.
func (k InputKey) Key() string { return string(k.ID) + "\x00" + k.Bridge + "\x00" + k.Endpoint }

// Equal reports whether o is the same key.
func (k InputKey) Equal(o InputKey) bool {
	return bytes.Equal(k.ID, o.ID) && k.Bridge == o.Bridge && k.Endpoint == o.Endpoint
}
