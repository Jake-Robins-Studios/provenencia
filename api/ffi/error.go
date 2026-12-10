package ffi

import (
	"errors"

	"github.com/Jake-Robins-Studios/provenencia/api/ffi/handlers"
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"google.golang.org/protobuf/proto"
)

// EncodeError maps err to a protobuf Error payload for provenencia_call status 1.
func EncodeError(err error) ([]byte, error) {
	ae := apperr.From(err)
	msg := &engine.Error{
		Code:   ae.Code(),
		Kind:   protoKind(ae.Kind()),
		Params: ae.Params(),
	}
	var saved *handlers.SavedNotReadError
	if errors.As(err, &saved) {
		msg.Effects = saved.Effects
	}
	return proto.Marshal(msg)
}

func protoKind(k apperr.Kind) engine.ErrorKind {
	switch k {
	case apperr.KindUser:
		return engine.ErrorKind_ERROR_KIND_USER
	case apperr.KindConflict:
		return engine.ErrorKind_ERROR_KIND_CONFLICT
	case apperr.KindNotFound:
		return engine.ErrorKind_ERROR_KIND_NOT_FOUND
	default:
		return engine.ErrorKind_ERROR_KIND_INTERNAL
	}
}
