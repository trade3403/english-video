class SentenceRepeat {
  int index = 0;
  int limit = 1;
  int completed = 0;
  bool active = false;

  void start(int sentence) {
    index = sentence;
    completed = 0;
    active = true;
  }

  bool finish() {
    if (!active) return false;
    completed++;
    if (limit != 0 && completed >= limit) active = false;
    return active;
  }

  void stop() { active = false; }
}
