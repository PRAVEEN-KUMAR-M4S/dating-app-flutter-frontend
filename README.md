# Kindred — Mini Dating App

Four-screen dating app for the CloudChemistry full stack technical round.
Flutter + Firebase Auth + Cloud Firestore, with a Node.js/Express API (Firebase
Admin) for signup, swipes, matches and Cloudinary photo uploads.

- **Flutter repo:** https://github.com/PRAVEEN-KUMAR-M4S/dating-app-flutter-frontend
- **Node repo:** https://github.com/PRAVEEN-KUMAR-M4S/dating-app-backend
- **APK:** shared separately with the reviewer (release build)
- **Live API:** https://dating-app-backend-i5q5.onrender.com · Swagger docs at `/docs`

## Test accounts

Two test accounts are in the live Firebase project. Login details are shared
privately with the reviewer and are not written in any repo.

The project also has 8 fictional adult profiles with photo placeholders:
Ananya 24, Rahul 27, Meera 23, Arjun 29, Diya 25, Nikhil 28, Sara 26, Aditya 24.

## Screens

1. **Login and Register** — email and password, date of birth at sign-up, 18+
   check on client and server, inline error messages, session persists after
   reopen, logout from Profile.
2. **Profile** — full name, gender, city, short bio, age from date of birth,
   multi-select interests, photo upload, latest data loaded on open.
3. **Discover** — photo, first name, age, city, interests, Accept and Decline.
   Own and already decided profiles stay hidden.
4. **My Matches** — mutual matches only, newest first, with photo, first name,
   age, city and match date. Updates live for both users. Shows "No matches yet" when empty.

## Setup

**Backend** (Node.js 22+): create `server/.env`, then run.

```env
PORT=3000
HOST=0.0.0.0
FIREBASE_PROJECT_ID=dating-app-d522f
GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/firebase-service-account.json
CLOUDINARY_CLOUD_NAME=...
CLOUDINARY_API_KEY=...
CLOUDINARY_API_SECRET=...
```

```bash
cd server && npm install && npm start     # http://localhost:3000/health
```

**Rules:** from the folder that holds `firestore.rules`, `firebase.json` and
`.firebaserc`:

```bash
CI=true firebase deploy --only firestore:rules --project dating-app-d522f
```

**Flutter app** (Flutter 3.38+):

```bash
cd dating_app && flutter pub get
# API URL is in lib/core/config/app_config.dart (Render URL by default)
flutter run
flutter build apk --release               # build/app/outputs/flutter-apk/
```

Firebase config files for project `dating-app-d522f` are already in the repo
(`android/app/google-services.json`, `lib/firebase_options.dart`). Replace them
to use your own project. Fictional profiles live in the live Firestore project;
there is no seed script. Never commit `.env` or the service-account file.
`server/README.md` explains every file, endpoint and data model.

## Key decisions

- **Private and public data are split.** `users/{uid}` holds `fullName` and
  `dob`; `profiles/{uid}` holds public profile data. Email exists only in
  Firebase Auth, never in Firestore.
- **Server owns age and the 18+ rule.** `POST /signup/complete` validates the
  date, calculates age in UTC, writes both documents in one transaction and
  deletes the Auth account if the user is under 18.
- **Matching on the server.** `POST /swipes` saves an accept or decline, then
  creates one match in a transaction only when both accepted. Declines never
  match. The match ID is the two sorted uids joined by `_`, so a pair can never
  get two matches. Repeating a swipe is safe.
- **Security rules deny by default.** Owner-only profile edits and private
  data, no client writes to swipes or matches, and a match is readable only by
  its two users. Field checks repeat the form limits and keep `age` fixed.
- **Layers:** Handler → Service → Repository → Firestore. Only repositories
  touch Firestore.
- **Optimistic swipes.** The card leaves at once and the server call runs behind
  it. Errors show a short message and roll the choice back.
- **Live matches.** `GET /matches` plus a Firestore listener on matches that
  contain my uid, so both users see a new match at once.
- **Photos through the server.** The app compresses the image; the API checks
  it, uploads it to Cloudinary under the user's folder, saves the fields, then
  deletes the old photo.
- **`GET /matches`** verifies the Firebase ID token, takes the uid from the
  token, and returns `uid, firstName, age, city, imageUrl, matchedAt` as a JSON
  array, `[]` when empty, and `401` for a missing or bad token.

## Limitations

- Chat, calls, notifications, location matching, payments, recommendations and
  unmatch are out of scope. Age and interest filters are not built.
- Fictional profiles use placeholders, not real photos.
- One photo per profile. No account deletion or password reset screen.
- Render free tier sleeps when idle, so the first request can take about 15
  seconds. The app timeout is 60 seconds.
- The release APK is signed with the debug key. That is fine for review, not
  for the Play Store.
- Profile edits use Firestore directly from the app with security rules.
  Signup, swipes, matches and photo uploads go through the Express API.

## AI tools used

- **Freebuff** (AI coding agent) helped write, refactor, review and document the
  code. Design choices, tests and final checks were done by the developer.
