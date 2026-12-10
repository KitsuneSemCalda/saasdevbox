package main

import (
	"context"
	"errors"
	"sync"
)

// fake is an in-memory API with the same rules as the Rails one, for tests.
type fake struct {
	mu    sync.Mutex
	notes []Note
	err   error // returned by every call when set
}

var errDown = errors.New("down")

func (f *fake) List(context.Context) ([]Note, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.err != nil {
		return nil, f.err
	}
	return append([]Note(nil), f.notes...), nil
}

func (f *fake) Add(_ context.Context, title string) (Note, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.err != nil {
		return Note{}, f.err
	}
	if title == "" {
		return Note{}, &invalidError{messages: []string{"Title can't be blank"}}
	}
	note := Note{ID: len(f.notes) + 1, Title: title}
	f.notes = append(f.notes, note)
	return note, nil
}
