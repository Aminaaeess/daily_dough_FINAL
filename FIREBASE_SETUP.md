# Daily Dough — Firebase тохиргоо

## Бүтэц: Public ба Private

| Хэсэг | Хаана | Хэн уншина | Хэн бичнэ |
|---|---|---|---|
| **Public config** (API key, app ID…) | `env.json` → `--dart-define` | Апп өөрөө | — (Git-д орохгүй) |
| **Public data** | Firestore `public/app_config` | Бүгд | Зөвхөн Firebase Console |
| **Private data** (task-ууд) | Firestore `users/{uid}/tasks` | Зөвхөн эзэн | Зөвхөн эзэн |
| **Private key** (service account) | Зөвхөн сервер / Cloud Functions | — | **Аппад хэзээ ч бүү хий** |

> ⚠️ Firebase-ийн client API key нь жинхэнэ "нууц" биш — апп дотор ордог тул хэн ч задалж харж чадна. `env.json` нь зөвхөн Git-ээс нуух зорилготой. Жинхэнэ хамгаалалт бол **Security Rules + API key restriction + App Check**.

## Файлууд

```
lib/
  main.dart                     ← UI (Firestore-той холбогдсон)
  models/task.dart              ← Task model
  data/auth_service.dart        ← Email/нууц үгээр нэвтрэлт (хэрэглэгч бүр өөрийн uid)
  pages/login_page.dart         ← Нэвтрэх / Бүртгүүлэх хуудас
  theme/app_colors.dart         ← Өнгөнүүд
  data/task_repository.dart     ← PRIVATE: users/{uid}/tasks
  data/public_config.dart       ← PUBLIC: public/app_config
  firebase/firebase_options.dart← env.json-оос түлхүүр уншина
firestore.rules                 ← Аюулгүй байдлын дүрэм
env.example.json                ← Загвар (Git-д орно)
env.json                        ← Жинхэнэ утга (Git-д ОРОХГҮЙ)
```

## Алхмууд

1. **Firebase project үүсгэх** — console.firebase.google.com
2. **Authentication → Sign-in method → Email/Password**-г идэвхжүүлэх (апп нэвтрэх/бүртгүүлэх хуудастай)
3. **Firestore Database** үүсгэх (production mode)
4. **Android ба iOS апп нэмэх** (Project settings → Your apps). iOS bundle ID нь Xcode-ынхтой ижил байх ёстой.
5. Тэндээс утгуудыг аваад `env.example.json`-г `env.json` болгон хуулж бөглөх:
   ```bash
   cp env.example.json env.json
   ```
6. `.gitignore.additions` доторх мөрүүдийг `.gitignore`-д нэмэх
7. Package суулгах:
   ```bash
   flutter pub add firebase_core firebase_auth cloud_firestore shared_preferences
   ```
8. Rules deploy хийх:
   ```bash
   npm install -g firebase-tools
   firebase login
   firebase init firestore   # firestore.rules-г сонгоно
   firebase deploy --only firestore:rules
   ```
9. **Public document үүсгэх** — Firestore Console дээр `public` collection → `app_config` document:
   - `tipTitle` (string): Keep it simple
   - `tipMessage` (string): Daily Dough is made for the little things…
   - `latestVersion` (string): 1.0
10. Ажиллуулах:
    ```bash
    flutter run --dart-define-from-file=env.json
    ```
    VS Code дээр `.vscode/launch.json` автоматаар үүнийг хийнэ.

## Нэмэлт хамгаалалт (заавал зөвлөнө)

- **API key restriction:** Google Cloud Console → APIs & Services → Credentials → key бүр дээр Android key-г package name + SHA-1-ээр, iOS key-г bundle ID-аар хязгаарлах.
- **App Check:** Firebase Console → App Check → Android: Play Integrity, iOS: App Attest. Ингэвэл зөвхөн таны жинхэнэ апп Firestore-д хандана.
- **Service account JSON** (`*-firebase-adminsdk-*.json`) бол жинхэнэ private key. Үүнийг зөвхөн сервер эсвэл Cloud Functions дээр ашиглана.

## Анхаарах зүйл

- Хуучин `SharedPreferences` доторх task-ууд Firestore руу автоматаар шилжихгүй (одоогоор зөвхөн demo өгөгдөл байсан). Dark mode тохиргоо `SharedPreferences`-д хэвээр үлдсэн.
- Firestore offline cache-тай тул интернэтгүй үед ч ажиллаж, холбогдмогц sync хийнэ. Анх нээхэд (anonymous нэвтрэлтэд) интернэт хэрэгтэй.
- Дараа нь Apple/Google нэвтрэлт нэмбэл `linkWithCredential` ашиглаж anonymous хэрэглэгчийн task-уудыг алдахгүй үлдээж болно.
