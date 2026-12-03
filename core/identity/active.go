package identity

import (
	"encoding/json"
	"errors"
	"path/filepath"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
)

const ActiveFileName = "active-project.json"

var (
	ErrActiveNotFound = apperr.New(apperr.CodeInstallNotFound, apperr.KindNotFound)
	ErrActiveInvalid  = apperr.New(apperr.CodeInstallInvalid, apperr.KindUser)
)

// Active is the last project this install opened (not a catalog row).
type Active struct {
	ProjectDir string `json:"project_dir"`
}

func activePath(dir string) string {
	return filepath.Join(dir, ActiveFileName)
}

func validateActive(a Active) error {
	if strings.TrimSpace(a.ProjectDir) == "" {
		return ErrActiveInvalid
	}
	return nil
}

// LoadActive reads active-project.json from dir. A missing file is ErrActiveNotFound;
// a file that does not decode or validate is moved aside and is ErrActiveNotFound too.
func LoadActive(dir string) (*Active, error) {
	path := activePath(dir)
	b, err := readJSONFile(path)
	if err != nil {
		if errors.Is(err, errFileNotFound) {
			return nil, ErrActiveNotFound
		}
		return nil, err
	}
	var a Active
	if err := json.Unmarshal(b, &a); err != nil {
		return nil, setAside(path, ErrActiveNotFound)
	}
	a.ProjectDir = strings.TrimSpace(a.ProjectDir)
	if err := validateActive(a); err != nil {
		return nil, setAside(path, ErrActiveNotFound)
	}
	return &a, nil
}

// SaveActive writes active-project.json under dir (creating dir if needed).
func SaveActive(dir string, a Active) error {
	a.ProjectDir = strings.TrimSpace(a.ProjectDir)
	if err := validateActive(a); err != nil {
		return err
	}
	return writeJSONFile(activePath(dir), a)
}

// RemoveActive deletes active-project.json under dir. Missing file is not an error.
func RemoveActive(dir string) error {
	return removeJSONFile(activePath(dir))
}
