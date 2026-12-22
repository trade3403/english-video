package main

import (
	"testing"
	"time"
)

func TestScheduleReview(t *testing.T) {
	now := time.Date(2026, 12, 23, 8, 0, 0, 123456789, time.FixedZone("UTC+8", 8*3600))
	base := now.UTC().Truncate(time.Microsecond)
	cases := []struct {
		name      string
		interval  uint32
		reps      uint32
		grade     int
		wantDays  uint32
		wantReps  uint32
		wantDelay time.Duration
	}{
		{"again resets", 30, 5, 0, 0, 0, 10 * time.Minute},
		{"hard new", 0, 0, 1, 1, 1, 24 * time.Hour},
		{"hard rounds up", 3, 2, 1, 4, 3, 96 * time.Hour},
		{"good new", 0, 0, 2, 1, 1, 24 * time.Hour},
		{"good second", 1, 1, 2, 3, 2, 72 * time.Hour},
		{"good mature", 3, 2, 2, 6, 3, 144 * time.Hour},
		{"easy new", 0, 0, 3, 4, 1, 96 * time.Hour},
		{"easy mature", 10, 4, 3, 30, 5, 720 * time.Hour},
		{"cap", 365, 20, 3, 365, 21, 365 * 24 * time.Hour},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, err := scheduleReview(now, tc.interval, tc.reps, tc.grade)
			if err != nil || got.IntervalDays != tc.wantDays || got.Repetitions != tc.wantReps || !got.Due.Equal(base.Add(tc.wantDelay)) || got.Due.Location() != time.UTC {
				t.Fatalf("unexpected schedule: %+v, %v", got, err)
			}
		})
	}
	for _, grade := range []int{-1, 4} {
		if _, err := scheduleReview(now, 0, 0, grade); err == nil {
			t.Fatal("invalid grade accepted")
		}
	}
	if _, err := scheduleReview(now, 366, 1, 2); err == nil {
		t.Fatal("invalid interval accepted")
	}
	if _, err := scheduleReview(now, 1, ^uint32(0), 2); err == nil {
		t.Fatal("repetition overflow accepted")
	}
}
