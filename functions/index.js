const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();
const db = admin.firestore();

const MIN_ITEMS_FOR_ALERT = 6;
const STALE_THRESHOLD_PCT = 10;
const OLD_THRESHOLD_PCT   = 10;
const AUDIENCE = ['admin'];

exports.onPredictionAdded = functions.database
  .ref('/egg_predictions/{pushId}')
  .onCreate(async (snap, ctx) => {
    const data = snap.val() || {};
    const zones = normalizeZones(data.zones || {});
    const c = countLabels(zones);
    const total = c.fresh + c.mid + c.old + c.stale + c.none;
    if (total === 0) return;

    await addNote({
      title: 'Batch scanned',
      desc: `Total ${total}. Fresh ${c.fresh}, Mid ${c.mid}, Old ${c.old}, Stale ${c.stale}.`,
      type: 'quality/batch_summary',
      extra: { source: 'rtdb', batchId: ctx.params.pushId, totals: c }
    });

    if (total >= MIN_ITEMS_FOR_ALERT) {
      const stalePct = (c.stale * 100) / total;
      const oldPct   = (c.old   * 100) / total;
      if (stalePct >= STALE_THRESHOLD_PCT) {
        await addNote({
          title: 'High stale rate',
          desc: `Stale ${stalePct.toFixed(1)}% (≥ ${STALE_THRESHOLD_PCT}%).`,
          type: 'quality/threshold_stale',
          sev: 'medium',
          extra: { batchId: ctx.params.pushId, pct: stalePct, totals: c }
        });
      }
      if (oldPct >= OLD_THRESHOLD_PCT) {
        await addNote({
          title: 'High old rate',
          desc: `Old ${oldPct.toFixed(1)}% (≥ ${OLD_THRESHOLD_PCT}%).`,
          type: 'quality/threshold_old',
          sev: 'medium',
          extra: { batchId: ctx.params.pushId, pct: oldPct, totals: c }
        });
      }
    }
  });

function normalizeZones(z) {
  const out = {};
  Object.entries(z || {}).forEach(([k, v]) => {
    out[k] = (v && typeof v === 'object' && 'label' in v) ? String(v.label) : String(v ?? '');
  });
  return out;
}
function countLabels(z) {
  let fresh=0, mid=0, old=0, stale=0, none=0;
  for (const v of Object.values(z)) {
    const s = String(v).toLowerCase();
    if (s.includes('fresh')) fresh++;
    else if (s.includes('mid')) mid++;
    else if (s.includes('old')) old++;
    else if (s.includes('stale')) stale++;
    else none++;
  }
  return {fresh, mid, old, stale, none};
}
async function addNote({ title, desc, type, sev='low', extra={} }) {
  await db.collection('notification_database').add({
    title, description: desc, name: type, severity: sev,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
    read: false, audience: AUDIENCE, ...extra
  });
}
