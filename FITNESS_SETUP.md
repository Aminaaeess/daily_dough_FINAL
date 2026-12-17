# Daily Dough — Фитнес апп суулгах заавар

## 1. Файлуудаа хуулах

Энэ zip доторх `lib/` хавтсыг төслийнхөө `lib/`-ийн дээр хуулна. **Хуучин файлуудаас хадгалах нь:**

- `lib/theme/app_colors.dart` — таны өнгө (энэ zip-д байхгүй, хуучнаараа үлдэнэ)
- `lib/firebase/firebase_options.dart` — Firebase түлхүүр
- `lib/pages/login_page.dart`, `lib/data/auth_service.dart` — нэвтрэлт

`lib/main.dart` **шинээр солигдоно.** Хуучин `models/task.dart`, `data/task_repository.dart` ашиглагдахгүй болно — устгаж болно.

```
lib/
  main.dart                       ← Firebase, нэвтрэлт, 5 табтай үндсэн хэсэг
  theme/app_theme.dart            ← өнгө, текстийн хэмжээ (AppColors дээр суурилсан)
  widgets/glass.dart              ← шилэн карт, товчнууд, зураг
  widgets/glass_nav.dart          ← доод шилэн цэс
  widgets/charts.dart             ← дугуй, шугаман, баганан график
  widgets/video_box.dart          ← YouTube / mp4 видео тоглуулагч
  widgets/week_strip.dart         ← 7 хоногийн өдрүүд
  models/fitness.dart             ← Workout, Exercise, Challenge, Session, Post
  data/seed_data.dart             ← анхны 4 дасгал, 3 сорилт
  data/fitness_repository.dart    ← Firestore-той ажиллах бүх зүйл
  data/stats.dart                 ← минут, илчлэг, дараалал тооцох
  utils/dates.dart, settings.dart
  pages/ home, overview, progress, workouts, exercise, timer,
         active_workout, community, challenges, challenge_detail, profile
firestore.rules                   ← шинэ аюулгүй байдлын дүрэм
```

## 2. Нэвтрэлт

`main.dart` нь нэвтрээгүй үед таны `LoginPage()`-г харуулна, нэвтэрмэгц автоматаар апп руу орно.
Хэрэв таны `login_page.dart` нэвтэрсний дараа `Navigator.push...` хийж хуучин нүүр хуудас руу шилждэг бол тэр мөрийг **устгаарай** — одоо `AuthGate` өөрөө шилжүүлнэ.
`LoginPage` параметр шаарддаг бол `main.dart` доторх `const LoginPage()`-г тааруулж засна.

## 3. Package

Шинэ package хэрэггүй — `pubspec.yaml`-д байгаа `firebase_core`, `firebase_auth`, `cloud_firestore`, `shared_preferences`, `youtube_player_iframe`, `video_player`-ийг ашиглана.

```bash
flutter pub get
flutter analyze
flutter run --dart-define-from-file=env.json
```

**Android:** `android/app/src/main/AndroidManifest.xml` дотор (`<application>`-ий гадна) интернэт зөвшөөрөл байх ёстой:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## 4. Firestore дүрэм

```bash
firebase deploy --only firestore:rules
```

## 5. Зураг, видео нэмэх

Апп эхэндээ `seed_data.dart`-ийн дасгалуудыг зураггүйгээр (шар талбайтай) харуулна.
Зураг, видео нэмэхдээ Firebase Console → Firestore → **`workouts`** collection үүсгээд, document ID-г `morning-stretch` гэх мэтээр (seed-тэй ижил) өгнө. Ингэвэл Firestore-ийнх seed-ийг орлоно.

Жишээ document (`workouts/morning-stretch`):

| Талбар | Төрөл | Жишээ |
|---|---|---|
| title | string | Өглөөний сунгалт |
| category | string | Сунгалт / Хүч / Кардио / Иога |
| level | string | Анхан шат |
| minutes | number | 10 |
| kcal | number | 45 |
| order | number | 1 |
| imageUrl | string | Firebase Storage-ийн зургийн линк |
| youtubeId | string | YouTube видеоны ID (`youtube.com/watch?v=`**`ЭНЭ_ХЭСЭГ`**) |
| videoUrl | string | эсвэл mp4 линк (Storage) |
| exercises | array of map | доорх талбаруудтай |

`exercises` доторх map бүр: `name`, `detail` (жнь "8 удаа"), `seconds` (number), `focus`, `steps` (array of string), `warning`, `imageUrl`, `youtubeId`, `videoUrl`.

**Зураг оруулах:** Firebase Console → Storage → зургаа upload хийгээд → "Download URL"-г хуулж `imageUrl`-д тавина.

**Сорилт:** `challenges` collection, талбарууд: `title`, `days`, `minutesPerDay`, `color` (number, жнь `4294957133` = 0xFFFFD84D), `baseMembers`, `order`, `imageUrl`, `items` (array of map: `title`, `minutes`, `workoutId`, `imageUrl`).

Өөрийн апп-д assets ашиглах бол `assets/images/` хавтас үүсгээд `pubspec.yaml`-д нэмж, `imageUrl`-д `assets/images/cobra.jpg` гэж бичиж болно.

## 6. Ямар товч юу хийдэг вэ

| Дэлгэц | Товч | Үйлдэл |
|---|---|---|
| Нүүр | Профайл дүрс | Профайл таб |
| | 7 хоногийн өдөр | Тэр өдрийн минут, илчлэгийг харуулна |
| | Дүнгийн карт / Зорилгын карт | Ахиц таб |
| | Бүгдийг харах | Сорилтууд |
| | Дэлгэрэнгүй | Идэвхийн тойм |
| | Сүүлийн дасгал | Тэр дасгалын заавар |
| Тойм | ⓘ | Графикийн тайлбар |
| | 7 хоног / Сар | Хугацаа солих |
| Ахиц | ← / ⋯ | Нүүр рүү / өдрийн ба сарын зорилго тохируулах |
| | Өдрүүд | Өмнөх өдөр сонгох |
| | Зорилт чип | Сарын зорилго засах |
| | Ус | Дарж 1 аяга (250мл) нэмэх, удаан дарж хасах |
| Дасгал | 🔍 | Хайлт |
| | Ангилал | Шүүх |
| | ▶ | Заавар руу |
| | Бусад дасгал | Дээрх том карт руу сонгох |
| Заавар | ▶ видео | YouTube / mp4 тоглуулах |
| | 🔖 | Хадгалах (Firestore) |
| | Өмнөх / Дараагийн | Дасгал солих |
| | Эхлэх | Таймер |
| | ♪ | Дуу асаах/унтраах |
| Таймер | Раунд | Сонгох |
| | Хугацаа / Амралт | Гулсуулж тохируулах |
| | Эхлэх | Дасгал эхэлнэ |
| Явцад | ⏸ / ■ | Түр зогсоох / дуусгах → хадгална |
| Хамт олон | 🔔 | Таны постын лайк |
| | ↑ | Пост нийтлэх |
| | Нэгдэх | Сорилтууд |
| | Шинэ / Дагасан / Миний | Шүүх |
| | ♥ / 💬 / ⋯ | Лайк / сэтгэгдэл / дагах-устгах |
| Сорилт | 🚩 | Зөвхөн миний сорилт |
| | Нэгдэх | Нэгдэнэ (Firestore) |
| Сорилт дэлгэрэнгүй | 📅 | Өдрийн хуваарь |
| | Дасгал мөр / ▶ | Заавар |
| | Сорилтод нэгдэх / Өнөөдрийн дасгал | Нэгдэх / таймер |
| | Гарах | Сорилтоос гарах |
| Профайл | ✎ | Нэр засах |
| | Найзууд | Хамт олон → Дагасан |
| | Статистик / Дасгалын сан / Хадгалсан | Холбогдох хэсэг |
| | Дуу | Асаах/унтраах |
| | Гарах | Системээс гарах |

## 7. Анхаарах

- Алхам, зүрхний цохилтыг утасны мэдрэгчээс авах бол `health` package нэмэх шаардлагатай — одоогоор статистик нь таны хийсэн дасгал дээр суурилна.
- Илчлэг нь тооцоолсон дүн (дасгалын `kcal / minutes`).
