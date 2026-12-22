package main

import (
	"errors"
	"time"
)

const maxReviewInterval uint32 = 365

type reviewSchedule struct {
	Due          time.Time
	IntervalDays uint32
	Repetitions  uint32
}

// scheduleReview uses a bounded four-grade interval policy:
// 0 again, 1 hard, 2 good, 3 easy. It is deterministic and does not write storage.
func scheduleReview(now time.Time, interval, repetitions uint32, grade int) (reviewSchedule, error) {
	if grade < 0 || grade > 3 || interval > maxReviewInterval {
		return reviewSchedule{}, errors.New("invalid review state or grade")
	}
	now = now.UTC().Truncate(time.Microsecond)
	if grade == 0 {
		return reviewSchedule{Due: now.Add(10 * time.Minute)}, nil
	}
	if repetitions == ^uint32(0) {
		return reviewSchedule{}, errors.New("review repetitions exhausted")
	}
	var days uint32
	switch grade {
	case 1:
		days = max(1, (interval*12+9)/10)
	case 2:
		if repetitions == 0 {
			days = 1
		} else if repetitions == 1 {
			days = 3
		} else {
			days = max(1, interval*2)
		}
	case 3:
		days = max(4, interval*3)
	}
	days = min(days, maxReviewInterval)
	return reviewSchedule{
		Due:          now.Add(time.Duration(days) * 24 * time.Hour),
		IntervalDays: days,
		Repetitions:  repetitions + 1,
	}, nil
}
