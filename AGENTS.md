# MixMatch
Keep the Korean UI and the five-screen flow. Run dart analyze lib test, flutter test,
node --test server/check.cjs and flutter build web --no-web-resources-cdn before
committing a working increment. Record actual work in docs/progress.md. End each
commit with AI: 도구 / 받아들임 / 고침 / 버림. Never rewrite history.
Do not commit server/db.json, keys, user notes or personal test records.
Never represent a simulator as a device or generated examples as user research.

## Course checks
- Keep API_BASE in lib/config.dart, HTTP in lib/data/ and ChangeNotifier in lib/viewmodels/.
- Use Provider for cross-screen state. Preserve loading, retry, empty and data states.
- Document animation purpose in Korean and respect Reduce Motion.
- Use only isolated fixtures for automated writes. Keep the consent comparison local.
- Run ./tool/check.sh (including flutter analyze) before committing, then ./tool/review.sh after the local release tag.
- Record accepted, modified and discarded AI suggestions truthfully. For work without AI, use AI: 사용 안 함.
