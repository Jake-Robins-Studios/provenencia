package identity

import (
	"encoding/json"
	"errors"
	"io/fs"
	"os"
	"path/filepath"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
)

// damagedSuffix names the kept copy of a file that did not decode or validate.
const damagedSuffix = ".damaged"

var errFileNotFound = apperr.New(apperr.CodeFileNotFound, apperr.KindNotFound)

func readJSONFile(path string) ([]byte, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, errFileNotFound
		}
		return nil, err
	}
	return b, nil
}

// setAside moves a file that did not decode or validate to its kept copy beside
// it, replacing an earlier one, and answers notFound: the file reads as missing.
// A file another load already moved aside reads as missing too.
func setAside(path string, notFound error) error {
	if err := os.Rename(path, path+damagedSuffix); err != nil && !errors.Is(err, fs.ErrNotExist) {
		return err
	}
	return notFound
}

// writeJSONFile writes a synced temp file in the same folder, then renames it
// over path, so a cut-off write never leaves a half file under the real name.
func writeJSONFile(path string, v any) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	b, err := json.MarshalIndent(v, "", "  ")
	if err != nil {
		return err
	}
	b = append(b, '\n')
	f, err := os.CreateTemp(filepath.Dir(path), filepath.Base(path)+".*.tmp")
	if err != nil {
		return err
	}
	_, err = f.Write(b)
	if err == nil {
		err = f.Sync()
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil {
		err = os.Rename(f.Name(), path)
	}
	if err != nil {
		_ = os.Remove(f.Name())
	}
	return err
}

func removeJSONFile(path string) error {
	err := os.Remove(path)
	if err != nil && os.IsNotExist(err) {
		return nil
	}
	return err
}
