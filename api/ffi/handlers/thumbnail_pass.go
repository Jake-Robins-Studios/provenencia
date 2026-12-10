package handlers

import (
	"log"

	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/derivatives"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
)

// stageJob decodes one job outside the catalog session. Tests replace it to
// fail a stage with an error that is not a refusal.
var stageJob = (*derivatives.Job).Stage

// commitSession opens the session that commits one batch. Tests replace it to
// fail a session after earlier batches have committed.
var commitSession = withStaged

// thumbnailBatch is how many thumbnails one session commits, and so how many
// temp files a call holds open at once.
const thumbnailBatch = 16

// thumbnailPass makes the thumbnails a response carries without decoding
// inside a catalog session. A handler builds its response in its first
// session, calling need for each File that shows a thumbnail; need fills the
// ones that exist and records a job for the rest. After that session the
// handler calls run: it decodes each job outside the session and commits in
// small sessions, filling the response as it goes. Every response that
// carries a thumbnail path goes through one pass. A thumbnail that cannot be
// made is skipped: the response keeps its empty path and shows the plain tile.
type thumbnailPass struct {
	jobs   []*thumbnailJob
	byFile map[string]*thumbnailJob
}

// thumbnailFill sets the response field a thumbnail fills with its path. A File
// that shows none is never filled; the field keeps its empty value.
type thumbnailFill func(relPath string)

type thumbnailJob struct {
	job   *derivatives.Job
	fills []thumbnailFill
}

func (j *thumbnailJob) fill(relPath string) {
	for _, f := range j.fills {
		f(relPath)
	}
}

// need runs inside a session. A File that already has its thumbnail is filled
// at once, and one that never will is left empty; a File that needs one is
// recorded for run, once per File id, with every fill for it. fill may be nil.
func (p *thumbnailPass) need(c *database.Catalog, fileID []byte, fill thumbnailFill) error {
	if fill == nil {
		fill = func(string) {}
	}
	if len(fileID) != 16 {
		return nil
	}
	if j, ok := p.byFile[string(fileID)]; ok {
		j.fills = append(j.fills, fill)
		return nil
	}
	res, job, err := derivatives.Plan(c, fileID, derivatives.ThumbnailSpec())
	if err != nil {
		if derivatives.Refused(err) {
			return nil
		}
		return err
	}
	if job == nil {
		return fillLink(c, res, fill)
	}
	if p.byFile == nil {
		p.byFile = map[string]*thumbnailJob{}
	}
	j := &thumbnailJob{job: job, fills: []thumbnailFill{fill}}
	p.byFile[string(fileID)] = j
	p.jobs = append(p.jobs, j)
	return nil
}

// fillLink fills from a finished Result: the derived File's path, or nothing
// when the File shows none.
func fillLink(c *database.Catalog, res derivatives.Result, fill thumbnailFill) error {
	if res.Skipped || len(res.Link.DerivedFileID) != 16 {
		return nil
	}
	rel, err := derivedRelPath(c, res.Link)
	if err != nil {
		return err
	}
	if rel != "" {
		fill(rel)
	}
	return nil
}

// run makes the recorded thumbnails for a response that is already built, so
// it fails nothing: a job that cannot be made is skipped and logged, and a
// session that cannot open is logged once and ends the pass. Thumbnails already
// made stay; each followed its own committed Commit.
func (p *thumbnailPass) run(projectDir string) {
	if notMade, err := p.runThen(projectDir, nil); err != nil {
		log.Printf("provenencia: %d thumbnails not made: %v", notMade, err)
	}
}

// runThen makes the recorded thumbnails, in batches of thumbnailBatch: each
// batch decodes its jobs outside the session (withStaged), then commits them in
// one session. A job whose decode, commit or link read fails is skipped
// (Job.LogSkip logs a failure that is not a refusal). then, when not nil, runs
// inside the last batch's session, or in one session of its own when no job was
// recorded, so a write that needs the thumbnails shares their session. It
// returns the session's answer when then ran (then's own error, or the entry's
// writes.saved_not_read), or a session failure met before then ran, at once:
// no later batch runs and nothing is saved. With no job and no then, runThen
// opens no session. Beside the error it returns how many jobs the batches
// before the failure had not handled.
func (p *thumbnailPass) runThen(projectDir string, then func(*database.Catalog) error) (int, error) {
	if len(p.jobs) == 0 {
		if then == nil {
			return 0, nil
		}
		return 0, withProjectCatalog(projectDir, then)
	}
	dir, err := catalogsession.Key(projectDir)
	if err != nil {
		return len(p.jobs), err
	}
	for start := 0; start < len(p.jobs); start += thumbnailBatch {
		end := min(start+thumbnailBatch, len(p.jobs))
		batch := p.jobs[start:end]
		var staged []*thumbnailJob
		last := end == len(p.jobs)
		var stages ingest.Stages
		for _, j := range batch {
			s, err := stageJob(j.job, dir)
			if err != nil {
				j.job.LogSkip(err)
				continue
			}
			stages = append(stages, s)
			staged = append(staged, j)
		}
		if len(staged) == 0 && !(last && then != nil) {
			continue // every job was skipped at the stage: nothing to commit
		}
		var thenRan bool
		err := commitSession(projectDir, func(string) (ingest.Stages, error) {
			return stages, nil
		}, func(c *database.Catalog) error {
			for _, j := range staged {
				res, err := derivatives.Commit(c, j.job)
				if err == nil {
					err = fillLink(c, res, j.fill)
				}
				if err != nil {
					j.job.LogSkip(err)
				}
			}
			if last && then != nil {
				thenRan = true
				return then(c)
			}
			return nil
		})
		if thenRan {
			return 0, err
		}
		if err != nil {
			return len(p.jobs) - start, err
		}
	}
	return 0, nil
}
