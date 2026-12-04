// Synchronizes VISTA's clock with a reliable internet time source so the
// displayed time does not depend on the device's (possibly incorrect) clock.
let offset = 0; // ms to add to Date.now() to get server time

const ENDPOINTS = [
  "https://worldtimeapi.org/api/timezone/Asia/Manila",
  "https://timeapi.io/api/Time/current/zone?timeZone=Asia/Manila",
];

async function fetchWithTimeout(url: string, ms = 5000): Promise<Response> {
  const ctrl = new AbortController();
  const t = setTimeout(() => ctrl.abort(), ms);
  try {
    const res = await fetch(url, { signal: ctrl.signal, cache: "no-store" });
    return res;
  } finally {
    clearTimeout(t);
  }
}

async function tryEndpoint(url: string): Promise<Date | null> {
  try {
    const res = await fetchWithTimeout(url);
    if (!res.ok) return null;
    const json = await res.json();

    // worldtimeapi.org
    if (typeof json?.unixtime === "number") {
      return new Date(json.unixtime * 1000);
    }
    if (typeof json?.datetime === "string") {
      const d = new Date(json.datetime);
      if (!isNaN(d.getTime())) return d;
    }

    // timeapi.io
    if (json?.year && json?.month && json?.day) {
      const y = Number(json.year);
      const m = Number(json.month) - 1;
      const d = Number(json.day);
      const h = Number(json.hour ?? 0);
      const min = Number(json.minute ?? 0);
      const s = Number(json.seconds ?? json.second ?? 0);
      // Asia/Manila is UTC+8 (no DST)
      const utc = Date.UTC(y, m, d, h, min, s) - 8 * 60 * 60 * 1000;
      return new Date(utc);
    }
    if (typeof json?.dateTime === "string") {
      // Treat as Manila wall time
      const m = json.dateTime.match(
        /^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2}):(\d{2})/,
      );
      if (m) {
        const utc =
          Date.UTC(
            +m[1],
            +m[2] - 1,
            +m[3],
            +m[4],
            +m[5],
            +m[6],
          ) - 8 * 60 * 60 * 1000;
        return new Date(utc);
      }
    }
    return null;
  } catch {
    return null;
  }
}

export async function syncTime(): Promise<void> {
  for (const url of ENDPOINTS) {
    const server = await tryEndpoint(url);
    if (server) {
      offset = server.getTime() - Date.now();
      return;
    }
  }
  // leave offset as-is (fallback to system clock) if all fail
}

export function getSyncedNow(): Date {
  return new Date(Date.now() + offset);
}