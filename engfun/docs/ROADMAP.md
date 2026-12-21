# Engfun roadmap

F01 scaffold accepted; F02 home UI; F03 bilingual reading; F04 video and subtitles; F05 vocabulary; F06 listening; F07 AI speaking; F08 grammar; F09 profile and progress; F10 device testing and polish. Backend deferred; mock repository first; writing excluded. Hosted Android build first, iOS validation later.

F02 cloud acceptance completed (50590160953). Next F03 bilingual reading.

F03 accepted (50595285117). Next F04 video learning. Home screenshot capture passed (50595868940).

2026-12-20: F02.1 home layout revision CI 50597043271 succeeded, source a4ffc87adff60be72b801767cc1f1d91d76cdaee, screenshots 3a1f038. Analyze clean, 2 functional tests and 1 capture test passed, Gradle 55.5s, APK 84M. Photo assets and visual acceptance pending; search/notification placeholders. No artifacts. Next refine home imagery then F04.

2026-12-20: F02.2 vector illustration CI 50597456102 passed; source 880569049e61d57f172587f1a9ead347899a71a2, screenshots 566a1f3. Analyze clean, 2 functional tests and 1 capture test passed, Gradle 59.5s, APK 84M. Illustrations are local vectors, not photographs; visual acceptance pending. No artifacts. Next F04 video learning.

2026-12-20: F02.3 layout and original five-tab navigation accepted CI 50598101497, source afbb76796564a61255ca066192e2c45030d080d2, screenshots 1fdf19d. Analyze clean, 2 functional tests and 1 capture test passed, Gradle 73.8s, APK 84M. Preserve Home/Learn/AI speaking/Vocabulary/Profile tabs. Next F02.4 photographic assets; visual acceptance pending. No artifacts.

2026-12-20: F04.1 video catalog and detail CI 50598764691 passed, commit 625069fd3955c6ae23342a9aa809d4bd2955bd51. Gradle 60.8s, APK 84M. Mock catalog, category/level filters and navigation tested. Player not connected. Next F04.2 native-backed video player. No artifacts.

2026-12-20: F04.2 player integration CI 50599133356 passed, source f2e77fc90e1f6370c7d1b323a9f589833ddad76c. Analyze clean, 3 functional tests and 1 capture test, Gradle 106.8s, APK 88M, plugin cache 1548296488 bytes. NDK mismatch warning: pin 27.0.12077973 next. Native playback/device and iOS unverified. Next F04.3 subtitles. No artifacts.

2026-12-20: F04.3 merged bilingual subtitles accepted CI 50600787425, commit 67d567418b6f55a70ed6b245dcb18dd2b373c1d3. Analyze clean, 6 tests and 1 capture test passed, Gradle 55.9s, APK 88M. Four subtitle modes, active cue, seek callback and NDK 27 alignment. Mock subtitles and native playback still require device validation. Next F04.4 sentence repeat. No artifacts.

2026-12-20: F04.4 sentence repeat CI 50602729588 passed, commit 4dc47c503f121b8447a1fe51eff1237deab1f9ef. Analyze clean, 8 tests and 1 capture test passed, Gradle 45.6s, APK 88M. Native timing and lifecycle behavior require device validation. Next F04.5 vocabulary lookup, favorites and learning history. No artifacts.

2026-12-20: F04.5 video vocabulary lookup, favorites and session history accepted CI 50604333228, commit bb995d2d697de01e151039920cb20eed98c4ffd3. Analyze clean, 10 tests and 1 capture test passed, Gradle 60.8s, APK 88M. F04.1-F04.5 build acceptance complete. Mock dictionary and in-memory history only; device playback, production content and persistence pending. Next F05 vocabulary and persistent storage. No artifacts.

2026-12-20: F05.1 vocabulary catalog CI 50606030483 passed, commit e1d703de53525ed134cbd67ea2d02607a66666a9. Analyze clean, 12 tests and 1 capture test passed, Gradle 64.5s, APK 88M. Six sample entries, search, filters and detail. Next F05.2 persistence. No artifacts.

2026-12-20: F05.2 local persistence CI 50607808267 passed, fix commit f33e1f1adb9a151734e7e2b519e4bacf5e577bea. Analyze clean, 14 tests and 1 capture test passed, APK build succeeded after Gradle retries; SharedPreferences favorites/history restore implemented. No artifacts. Next F05.3 shared vocabulary favorites across reading/video.

2026-12-20: F05.3 cross-module favorites CI 50609858258 passed, fix commit 6c7bc3394bcd055337c050fda5ebddd3f728e8ac. Analyze clean, 15 tests and 1 screenshot test passed, Gradle 54.5s, APK 90M. Reading vocabulary and video subtitles use shared persistent favorites. Example dictionary only; external dictionary/cloud sync pending. Next F05.4 spaced review and memory scheduling. No artifacts.

2026-12-20: F05.4 spaced review CI 50611022614 passed, commit 5eb4402f317bf17e0c988add9cb8beb7b65f4848. Analyze clean, 17 tests and 1 capture test passed, Gradle 64.6s, APK 90M. Review grades and persisted due schedule accepted. Next F05.5 vocabulary quiz and learning statistics. No artifacts.

2026-12-20: F05.5 vocabulary quiz and learning stats CI 50615658874 passed, commit 89e5e58d1a027fa9c58636d55dad94a955993cad. Analyze clean, 18 tests and 1 screenshot test passed, Gradle 69.4s, APK 90M. Quiz score persistence and wrong-answer review scheduling accepted. Mock question bank; production content and device verification pending. F05.1-F05.5 build acceptance complete. Next F06 listening training. No artifacts.

2026-12-20: F06.1 listening course catalog CI 50618587651 passed, commit c5a26e69f3bf9cf94dac7b739f3a09eaf1e21461. Analyze clean, 20 tests and 1 capture test passed, Gradle 70.9s, APK 90M. Category, CE/EN search, level filters and detail page accepted. Sample/mock course content; audio not yet integrated. Next F06.2 audio playback controls. No artifacts.

2026-12-20: F06.2 audio player CI 50620049731 passed, commit bd693e2688b26fa1c73b2c92a507eec04a67cafe. Analyze clean, 20 tests and 1 capture test passed, Gradle 66.6s, APK 90M. Playback controls, seek and speed control accepted with public demo audio; production listening assets and device verification pending. Next F06.3 comprehension quiz. No artifacts.

2026-12-20: F06.3 listening comprehension quiz CI 50622968471 passed, fix commit 3bc1bb668568e8d358490d170437066a2d982905. Analyze clean, 22 tests and 1 capture test passed, Gradle 56.5s, APK 90M. Comprehension questions, answer feedback, explanations and score view accepted. Question/audio content is still sample data and not yet linked to synchronized transcripts. Next F06.4 scoring, wrong-answer history and listening statistics. No artifacts.

2026-12-20: F06.4 listening scoring and wrong-answer history CI 50627540407 passed, fix commit e091212998a1710ff513d3b27142d9688670ddce. Analyze clean, 23 tests and 1 capture test passed, Gradle 55.5s, APK 90M. Persisted listening score, accuracy and wrong-answer counts accepted. Demo content and device/audio validation pending. F06.1-F06.4 build acceptance complete. Next F07.1 AI speaking conversation UI and session model. No artifacts.

2026-12-20: F07.2 speech recognition CI 50630641395 passed, fix commit 6eb72779de96a7a7dd5225ad38c7fa401cace050. Analyze clean, 24 tests and 1 capture test passed, Gradle 108.7s, APK 90M. speech_to_text integration and microphone permission compile accepted. Device microphone and platform speech service still require real-device validation. Next F07.3 AI live conversation service integration. No artifacts.

2026-12-20: F07.3 speaking service adapter CI 50633956149 passed, fix commit c7248fb5016143246231f309822254c49374ade6. Analyze clean, 24 tests and 1 capture test passed, Gradle 75.0s, APK built. HTTP service adapter with timeout/error handling and demo fallback accepted. Real AI endpoint and secure backend credentials not configured. Next F07.4 pronunciation feedback and speaking score prototype. No artifacts.

2026-12-20: F07.4 speaking feedback CI 50646641933 passed, fix commit f25369d320f51a123f9295cf6ce3b70cba52805d. Analyze clean, 26 tests and 1 capture test passed, Gradle 65.5s, APK built. Text-based heuristic speaking feedback accepted; not phoneme/accent assessment. F07.1-F07.4 build acceptance complete. Next F08.1 grammar lesson catalog and topic detail. No artifacts.

2026-12-20: F08.1 grammar catalog CI 50648493932 passed, commit fc3fbf743cd3a87713c5bc6bdad204df61d2d559. Analyze clean, 28 tests and 1 capture test passed, Gradle 59.8s, APK built. A2/B1/B2 filtering, bilingual search, topic details and example sentences accepted. Sample grammar content only. Next F08.2 grammar practice exercises. No artifacts.

2026-12-21: F08.2 grammar practice CI 50655673304 passed, commit 42e11fc83bb8b4210b20409a94593d719fce0a2a. Analyze clean, 30 tests and 1 capture test passed, Gradle 51.4s, APK built. Practice question bank and answer feedback tested; lesson detail practice entry still needs wiring (not present in current grammar.dart). Next F08.3 wrong answers and favorites. F07 multi-turn speaking regression coverage also remains incomplete. No artifacts.

2026-12-21: F08.3 CI 50747949899 passed at d5049e3242c83ddd97055a125abf8d1d809f5ea1. Analyze clean, 31 tests plus 1 screenshot test passed, Gradle 74.4s, APK built. Local wrong answers and favorites storage tested; practice entry wired. Initial favorite indicator and cross-device sync remain limitations. Next F08.4 grammar statistics. No artifacts.

2026-12-21: F08.4 CI 50750065046 passed at f2fbc904ea54a197b67559e908ecebb7d27163ca. Analyze clean, 32 tests plus 1 screenshot test passed, Gradle 63.8s, APK built. Local grammar statistics accepted at CI level. F08 basic CI complete; sample content and local-only storage remain. Next F09.1 profile. No artifacts.

2026-12-21: F09.1 CI 50754322303 passed at 2aada44d27007cbeab7fde81cad724c0e8b7eaed. Analyze clean, 33 tests plus 1 screenshot test passed, Gradle 52.6s, APK built. Local profile and five-tab navigation accepted. No account backend. Next F09.2 learning history.

2026-12-21: F09.2 CI 50756508091 passed at f7a51054149dcbd531959901cfa6b5b2b460d640. Analyze clean, 34 tests plus 1 screenshot test passed, Gradle 52.2s, APK built. Unified local history displays existing video, vocabulary, listening and grammar records; reading and speaking duration not tracked. Next F09.3 study plan.

2026-12-21: F09.3 CI 50758839189 passed at fd298b840b3837e2fff77f2dd1998cbe5c759d41. Analyze clean, 35 tests plus 1 screenshot test passed, Gradle 62.7s, APK built. Daily goals and manual checklist persistence accepted. Actual learning duration not tracked. Next F09.4 settings.

2026-12-21: F09.4 CI 50761399954 passed at 9901ff28be765dc8b9ade4b9796c4814a76497f1. Analyze clean, 36 tests plus 1 screenshot test passed, Gradle 47.3s, APK built. Theme preferences and about page accepted. F09 basic CI complete. Next F10.1 responsive UI and accessibility. Account sync and other preferences remain pending.

2026-12-21: F10.1 CI 50766200877 passed at 095c029102ccb96f79e595068e4f3c1d7fc1cc89. Analyze clean, 37 tests plus 1 screenshot test passed, Gradle 75.7s, APK built. Responsive home layout tested; full visual reference matching and physical device validation remain pending. Next F10.2 resource management.

2026-12-21: F10.2 CI 50767872468 passed at 6f88fd43a5b1990c8514fedb6664a46bb04ca350. Analyze clean, 37 tests plus 1 screenshot test passed, Gradle 74.9s, APK built. Subtitle cue caching and multi-turn speaking regression accepted. No measured device performance gains. Next F10.3 physical device validation; no physical device confirmed.

2026-12-21: F10.3 tooling CI 50768850505 succeeded at 20f245606edb432d7084094cd9d6046aae3cade6; test APK publication CI 50769753619 succeeded at b20c7722a2327eaca5200a6832e6ad0d59153bd7. Analyze clean, 37 tests and 1 screenshot test passed. Debug APK 90M published at https://github.com/trade3403/english-video/releases/tag/engfun-test-b20c7722a232 . SHA256 e3b7e2da46fd4862311f01269c48efb2340217b85afe35abf04008b4813062dd. No Actions artifacts. Physical device acceptance pending user testing; production release not accepted. Await user findings before further changes.

2026-12-21: F11 learning hub and main-tab layout CI 50778426779 passed at 44b8fc066288d1f4c9901d7e87db6c466dd36fd5; 37 tests and 1 capture test, 10 PNGs committed at c2bca322c654c08d4b48760552fbca96e2408f1e. All ten images inspected: home and learning hub accepted for this iteration; speaking and vocabulary duplicate headings removed, further visual redesign required, profile redesign pending. Physical device acceptance pending. No Actions artifacts. Next vocabulary and word detail UI.

2026-12-21: F11 vocabulary and word detail UI iteration accepted in widget CI 50783925526, tested code 87074230ff27185c61404a9efe7b70f9126cba1d, screenshot commit 0f59b7c8309043a24bce3012118343b13fc197ec. Flutter analyze clean; 38 tests plus 1 capture test passed; all 12 PNG presence checks and Android debug APK Release succeeded; zero Actions artifacts. Visually inspected vocabulary-light/dark and word-detail-light/dark: IPA /lɜːn/ rendered correctly and empty quiz accuracy is consistently a dash, no visible clipping in inspected viewport. Shared favorites interaction test passed. APK device font fallback, physical-device validation, real dictionary remain pending. Next speaking UI: scene panel, readable chat, truthful service label, expandable text-only feedback, small-screen tests and feedback screenshots. New speaking changes are not yet accepted.

2026-12-21: F11 speaking UI iteration accepted in widget CI 50788946189 (run #71, android job 156733992486), tested code f7ea2e8f23ed18840a31bec302fc2cb724af93e1, screenshot commit 257335671e23703ecb3cc48cd30e89c138987600. Flutter analyze clean, 40 tests plus 1 capture test passed, 14 PNG presence checks and debug APK Release succeeded, zero Actions artifacts. Personally inspected the four speaking and speaking-feedback light/dark PNGs: topic controls, local demo label, conversation, expanded text-only assessment disclaimer, input and navigation visible; older greeting partially scrolled out in feedback capture as expected in scrollable chat. Narrow viewport and increased text scale tests passed. Actual microphone, external AI and physical device remain unverified. Next video/listening course catalog and detail UI with responsive tests and 8 additional captures; new changes pending CI. Media and subtitles remain explicitly test resources, not production lessons.

2026-12-21: F11 video/listening widget UI accepted at 4e5e8bab58f5b4c748bf9cc81fcc09da93054912, CI 50809032981 (#73, Android job 156802076483), screenshot commit 4207667410db6ee03c504de120618a93267e8f83. Analyze clean, 46 tests plus 1 capture test passed, 22 PNG presence checks, debug APK Release succeeded, zero Actions artifacts. Personally opened all eight video/listening list/detail light/dark PNGs at screenshot commit; subtitle contractions and theme-aware subtitle borders corrected, visible text readable. Listening audio panel border remains a minor styling inconsistency (not a functional blocker). Media loading/playback on physical devices and real course/audio/subtitle resources are not accepted. Next reading/grammar layout, responsive interactions and eight additional screenshots; new code requires CI and visual acceptance.

2026-12-21: F11 reading/grammar widget UI accepted at 124cc09f312ef6aed96ebc46360bed3b65f054db, CI 50830256656 (#75, Android job 156875334232), screenshot commit 39da649bd04aa6b8f89b63667f049ed071b73d20. Analyze clean, 50 tests plus 1 capture test passed, 30 PNG checks and 90M debug APK Release succeeded. Both grammar narrow-screen tests passed, including wrong-answer persistence. Personally opened all eight reading/grammar light/dark PNGs: bilingual paragraphs, controls, grammar catalog/detail, question and fixed submit visible and readable; black option borders are a minor styling inconsistency, and practice screenshot is pre-answer only. Real news, expanded grammar content and device validation remain pending. Next vocabulary/listening quiz and spaced review UI, responsive interaction tests and additional captures; new code not yet accepted. No Actions artifact upload step.
