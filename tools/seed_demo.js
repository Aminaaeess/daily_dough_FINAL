#!/usr/bin/env node
/*
 * Daily Dough — demo history + community content.
 *
 *   node seed_demo.js you@example.com          add 30 days of history + community posts
 *   node seed_demo.js you@example.com --clean  remove everything this script added
 *
 * Needs tools/service-account.json (Firebase Console → Project settings →
 * Service accounts → Generate new private key). Never put that file in the app
 * or in git. Runs with admin rights, so Firestore rules do not apply.
 * Everything written is marked (demo: true, demo_* ids, users/{uid}.demoDays)
 * so --clean can find it again.
 */
const path = require('path');
const admin = require('firebase-admin');

const email = process.argv[2];
const clean = process.argv.includes('--clean');
if (!email || !email.includes('@')) {
  console.error('Хэрэглээ: node seed_demo.js таны@имэйл.com [--clean]');
  process.exit(1);
}

admin.initializeApp({ credential: admin.credential.cert(require(path.join(__dirname, 'service-account.json'))) });
const db = admin.firestore();
const { Timestamp, FieldValue } = admin.firestore;

const DEMO_USERS = [
  { uid: 'demo_bolor', name: 'Болор' },
  { uid: 'demo_temuulen', name: 'Тэмүүлэн' },
  { uid: 'demo_anu', name: 'Ану' },
  { uid: 'demo_saraa', name: 'Сараа' },
  { uid: 'demo_erdene', name: 'Эрдэнэ' },
  { uid: 'demo_nomin', name: 'Номин' },
];

const WORKOUTS = {
  stretch: { id: 'morning-stretch', title: 'Өглөөний сунгалт', category: 'Сунгалт', minutes: 10, kcal: 45 },
  strength: { id: 'strength-base', title: 'Хүчний суурь', category: 'Хүч', minutes: 20, kcal: 160 },
  cardio: { id: 'cardio-15', title: '15 минутын кардио', category: 'Кардио', minutes: 15, kcal: 150 },
  yoga: { id: 'yoga-flow', title: 'Оройн иога', category: 'Иога', minutes: 15, kcal: 60 },
};
const LIST = Object.values(WORKOUTS);

// Repeatable pseudo-random numbers, so every run gives the same history.
let seed = 20261217;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pick = (a) => a[Math.floor(rnd() * a.length)];

const pad = (n) => String(n).padStart(2, '0');
const dayKey = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
function at(daysAgo, h, m) {
  const d = new Date();
  d.setDate(d.getDate() - daysAgo);
  d.setHours(h, m, 0, 0);
  return d;
}
const ts = (d) => Timestamp.fromDate(d);

async function seedAll(uid) {
  const w = db.bulkWriter();
  const me = db.collection('users').doc(uid);

  // ---- workouts: a 12-day streak ending yesterday, lighter before that ----
  const sessions = [];
  const add = (wk, daysAgo, h, m, minutes = wk.minutes) =>
    sessions.push({
      workoutId: wk.id, title: wk.title, category: wk.category, minutes,
      kcal: Math.round((wk.kcal / wk.minutes) * minutes), date: ts(at(daysAgo, h, m)), demo: true,
    });
  // Yesterday: 30 minutes in total.
  add(WORKOUTS.stretch, 1, 7, 30);
  add(WORKOUTS.strength, 1, 18, 40);
  for (let d = 2; d <= 30; d++) {
    if (d > 12 && rnd() < 0.4) continue;
    const wk = pick(LIST);
    add(wk, d, pick([7, 8, 12, 18, 19]), pick([0, 15, 30, 45]), Math.max(5, wk.minutes + pick([-5, 0, 0, 5])));
    if (rnd() < 0.3) add(WORKOUTS.stretch, d, 7, 10);
  }
  for (const s of sessions) w.create(me.collection('sessions').doc(), s);

  // ---- water: today 1000 ml, earlier days 1200–2400 ml ----
  const demoDays = [];
  for (let d = 0; d <= 30; d++) {
    const key = dayKey(at(d, 12, 0));
    demoDays.push(key);
    const ml = d === 0 ? 1000 : Math.round((1200 + rnd() * 1200) / 50) * 50;
    w.set(me.collection('days').doc(key), { waterMl: ml }, { merge: true });
  }

  // ---- challenges: joined two, plus other members so counts look alive ----
  w.set(me.collection('challenges').doc('abs-30'), { title: '6 кубик гэдэс', joinedAt: ts(at(7, 9, 0)), demo: true });
  w.set(me.collection('challenges').doc('flex-24'), { title: 'Уян хатан бие', joinedAt: ts(at(2, 9, 0)), demo: true });
  w.set(db.doc(`challenges/abs-30/members/${uid}`), { joinedAt: ts(at(7, 9, 0)) });
  w.set(db.doc(`challenges/flex-24/members/${uid}`), { joinedAt: ts(at(2, 9, 0)) });
  const memberCounts = { 'abs-30': 34, 'flat-28': 27, 'flex-24': 41 };
  for (const [cid, n] of Object.entries(memberCounts)) {
    for (let i = 0; i < n; i++) {
      w.set(db.doc(`challenges/${cid}/members/demo_member_${i}`), { joinedAt: ts(at(Math.floor(rnd() * 20), 10, 0)) });
    }
  }

  // ---- community ----
  const others = DEMO_USERS.map((u) => u.uid);
  const posts = [
    { by: 'demo_bolor', h: 2, streak: 12, text: 'Өглөөний сунгалтаа 12 дахь өдрөө хийлээ! Эхэндээ хэцүү байсан ч одоо дасчихлаа.',
      comments: [['demo_anu', 'Гоё байна! Би ч бас 7 хоног болж байна.'], ['demo_nomin', 'Урам өгч байна, баярлалаа!']] },
    { by: 'demo_temuulen', h: 5, streak: 0, text: 'Кобра дасгалыг хэдэн секунд барих нь зөв бэ? Анхлан суралцагчдад зөвлөгөө өгөөч.',
      comments: [['demo_anu', '15–20 секундээс эхэлж, нуруу өвдөхгүй бол аажмаар 30 секунд болгоорой.'], ['demo_erdene', 'Мөрөө доош суллахаа мартаж болохгүй шүү.']] },
    { by: 'demo_saraa', h: 9, streak: 10, text: '"6 кубик гэдэс" сорилтын 10 дахь өдөр. Планкаа 40 секунд барьж чадлаа!',
      comments: [['demo_bolor', 'Хүчтэй! Дараа нь 1 минут болгоорой.']] },
    { by: 'demo_anu', h: 20, streak: 7, text: 'Өнөөдөр 2 литр ус ууж зорилгодоо хүрлээ. Утсандаа сануулга тавьсан нь их тусалсан.', comments: [] },
    { by: 'demo_erdene', h: 27, streak: 5, text: 'Оройн иога хийснээс хойш нойр минь сайжирсан юм шиг санагдаж байна.',
      comments: [['demo_saraa', 'Тийм ээ, хүүхдийн поз унтахын өмнө хамгийн тохиромжтой.']] },
    { by: 'demo_nomin', h: 31, streak: 3, text: 'Хамтдаа 15 минутын кардио хийх хүн байна уу? Орой 7 цагт эхэлье.',
      comments: [['demo_temuulen', 'Би орно!'], ['demo_bolor', 'Би ч бас.']] },
    { by: 'demo_bolor', h: 46, streak: 11, text: 'Олс үсрэлт хэцүү байвал эхлээд олсгүйгээр хэмнэлээ олоорой. Надад их тусалсан.', comments: [] },
    { by: 'demo_temuulen', h: 70, streak: 7, text: 'Анхны 7 хоногийн дараалал! Энд урам өгсөн бүгдэд баярлалаа.',
      comments: [['demo_saraa', 'Баяр хүргэе!']] },
  ];
  const nameOf = (id) => DEMO_USERS.find((u) => u.uid === id).name;
  for (const p of posts) {
    const created = new Date(Date.now() - p.h * 3600 * 1000);
    const likes = others.filter((id) => id !== p.by && rnd() < 0.6);
    const ref = db.collection('posts').doc();
    w.create(ref, { uid: p.by, author: nameOf(p.by), text: p.text, createdAt: ts(created), likes, streak: p.streak, demo: true });
    p.comments.forEach(([by, text], i) =>
      w.create(ref.collection('comments').doc(), {
        uid: by, author: nameOf(by), text, createdAt: ts(new Date(created.getTime() + (i + 1) * 20 * 60 * 1000)), demo: true,
      }));
  }

  w.set(me, { following: FieldValue.arrayUnion('demo_bolor', 'demo_saraa'), demoDays }, { merge: true });
  await w.close();
  console.log(`Нэмлээ: ${sessions.length} дасгал, ${demoDays.length} өдрийн ус, ${posts.length} пост, 2 сорилт.`);
}

async function deleteQuery(q, w) {
  const snap = await q.get();
  snap.docs.forEach((d) => w.delete(d.ref));
  return snap.size;
}

async function cleanAll(uid) {
  const w = db.bulkWriter();
  const me = db.collection('users').doc(uid);
  let n = 0;
  n += await deleteQuery(me.collection('sessions').where('demo', '==', true), w);
  n += await deleteQuery(me.collection('challenges').where('demo', '==', true), w);
  const meSnap = await me.get();
  for (const key of meSnap.get('demoDays') || []) w.delete(me.collection('days').doc(key));
  const posts = await db.collection('posts').where('demo', '==', true).get();
  for (const p of posts.docs) {
    n += await deleteQuery(p.ref.collection('comments'), w);
    w.delete(p.ref);
    n++;
  }
  for (const cid of ['abs-30', 'flat-28', 'flex-24']) {
    const members = await db.collection(`challenges/${cid}/members`).get();
    members.docs
      .filter((d) => d.id.startsWith('demo_') || (d.id === uid && cid !== 'flat-28'))
      .forEach((d) => { w.delete(d.ref); n++; });
  }
  w.set(me, { following: FieldValue.arrayRemove(...DEMO_USERS.map((u) => u.uid)), demoDays: FieldValue.delete() }, { merge: true });
  await w.close();
  console.log(`Устгалаа: ${n} жишээ бичлэг.`);
}

(async () => {
  const user = await admin.auth().getUserByEmail(email);
  console.log(`Хэрэглэгч: ${user.email} (${user.uid})`);
  if (clean) await cleanAll(user.uid);
  else await seedAll(user.uid);
  process.exit(0);
})().catch((e) => {
  console.error('Алдаа:', e.message);
  process.exit(1);
});
