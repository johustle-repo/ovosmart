"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
// functions/src/index.ts
const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();
const db = admin.firestore();
// ---- TWEAKS ----
const MIN_ITEMS_FOR_ALERT = 6; // need at least this many boxes
const STALE_THRESHOLD_PCT = 10; // alert if Stale % >= this
const OLD_THRESHOLD_PCT = 10; // alert if Old   % >= this
const AUDIENCE = ["admin"]; // who should see it
// RTDB path: /egg_predictions/{pushId}
// each item:
// { timestamp: "2025-06-06T00:20:05.024214", zones: { Box_1: "None", Box_2: "Stale (22+ days)", ... } }
exports.onPredictionAdded = functions.database
    .ref("/egg_predictions/{pushId}")
    .onCreate(async (snap, ctx) => {
    const data = snap.val() || {};
    const zones = normalizeZones(data.zones || {});
    const counts = countLabels(zones);
    const total = counts.fresh + counts.mid + counts.old + counts.stale + counts.none;
    if (total === 0)
        return;
    // 1) Batch summary
    await addNotification({
        title: "Batch scanned",
        description: `Total ${total}. Fresh ${counts.fresh}, Mid ${counts.mid}, ` +
            `Old ${counts.old}, Stale ${counts.stale}.`,
        type: "quality/batch_summary",
        severity: "low",
        extra: {
            source: "rtdb",
            batchId: ctx.params.pushId,
            timestamp: parseTimestamp(data.timestamp),
            totals: counts,
        },
    });
    // 2) Threshold alerts
    if (total >= MIN_ITEMS_FOR_ALERT) {
        const stalePct = (counts.stale / total) * 100;
        const oldPct = (counts.old / total) * 100;
        if (stalePct >= STALE_THRESHOLD_PCT) {
            await addNotification({
                title: "High stale rate",
                description: `Stale ${stalePct.toFixed(1)}% (≥ ${STALE_THRESHOLD_PCT}%) in batch ${ctx.params.pushId}.`,
                type: "quality/threshold_stale",
                severity: "medium",
                extra: { batchId: ctx.params.pushId, pct: stalePct, totals: counts },
            });
        }
        if (oldPct >= OLD_THRESHOLD_PCT) {
            await addNotification({
                title: "High old rate",
                description: `Old ${oldPct.toFixed(1)}% (≥ ${OLD_THRESHOLD_PCT}%) in batch ${ctx.params.pushId}.`,
                type: "quality/threshold_old",
                severity: "medium",
                extra: { batchId: ctx.params.pushId, pct: oldPct, totals: counts },
            });
        }
    }
});
// ---------- helpers ----------
function normalizeZones(z) {
    const out = {};
    Object.entries(z || {}).forEach(([k, v]) => {
        if (v && typeof v === "object" && "label" in v) {
            out[k] = String(v.label);
        }
        else {
            out[k] = String(v ?? "");
        }
    });
    return out;
}
function countLabels(zones) {
    let fresh = 0, mid = 0, old = 0, stale = 0, none = 0;
    for (const v of Object.values(zones)) {
        const s = v.toLowerCase();
        if (s.includes("fresh"))
            fresh++;
        else if (s.includes("mid"))
            mid++;
        else if (s.includes("old"))
            old++;
        else if (s.includes("stale"))
            stale++;
        else
            none++;
    }
    return { fresh, mid, old, stale, none };
}
function parseTimestamp(t) {
    try {
        if (typeof t === "number") {
            const ms = t.toString().length === 10 ? t * 1000 : t;
            return admin.firestore.Timestamp.fromDate(new Date(ms));
        }
        const iso = String(t ?? "").replace(" ", "T");
        return admin.firestore.Timestamp.fromDate(new Date(iso));
    }
    catch {
        return admin.firestore.Timestamp.now();
    }
}
async function addNotification(opts) {
    const payload = {
        title: opts.title,
        description: opts.description,
        name: opts.type,
        severity: opts.severity ?? "low",
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
        audience: AUDIENCE,
        ...opts.extra,
    };
    await db.collection("notification_database").add(payload);
}
//# sourceMappingURL=index.js.map