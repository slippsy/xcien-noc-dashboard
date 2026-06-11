// ─── Supabase data loader ────────────────────────────────────────────────────
// Fetches the 5 raw tables from Supabase via its auto-generated REST API,
// rebuilds the XCIEN data model from them, and mutates window.XCIEN in place
// (so any module that already captured the reference stays valid).
// If config is empty or any request fails, the app keeps the local mock data.
// app.jsx waits for window.XCIEN_READY before mounting React.

window.XCIEN_READY = (async function loadFromSupabase() {
  const cfg = window.XCIEN_CONFIG || {};
  if (!cfg.SUPABASE_URL || !cfg.SUPABASE_ANON_KEY) {
    console.info("[XCIEN] Supabase no configurado, usando datos mock locales.");
    return;
  }

  const headers = {
    apikey: cfg.SUPABASE_ANON_KEY,
    Authorization: "Bearer " + cfg.SUPABASE_ANON_KEY,
  };

  const get = async (table, order) => {
    const url = `${cfg.SUPABASE_URL.replace(/\/$/, "")}/rest/v1/${table}?select=*&order=${order}`;
    const res = await fetch(url, { headers });
    if (!res.ok) throw new Error(`${table}: HTTP ${res.status}`);
    return res.json();
  };

  try {
    const [nodes, links, isps, vrfs, alerts] = await Promise.all([
      get("nodes", "sort_order.asc"),
      get("ring_links", "id.asc"),
      get("isps", "id.asc"),
      get("vrfs", "sort_order.asc"),
      get("alerts", "minutes_ago.asc"),
    ]);

    // Map snake_case DB columns → camelCase model
    const raw = {
      nodes: nodes.map((n) => ({
        id: n.id, lat: +n.lat, lon: +n.lon, location: n.location,
        clients: n.clients, region: n.region,
      })),
      links: links.map((l) => ({
        a: l.a, b: l.b, km: +l.km, capacity: l.capacity,
        util: l.util, latency: +l.latency, loss: +l.loss,
      })),
      isps: isps.map((i) => ({
        id: i.id, name: i.name, ip: i.ip, capacity: i.capacity,
        utilPeak: i.util_peak, latency: +i.latency, packetLoss: +i.packet_loss,
        attachedTo: i.attached_to, status: i.status,
      })),
      vrfs: vrfs.map((v) => ({
        id: v.id, name: v.name, color: v.color, rd: v.rd, rt: v.rt,
        vlanRange: v.vlan_range, clients: v.clients, traffic: +v.traffic,
        range: v.ip_range, priority: v.priority,
      })),
      alerts: alerts.map((a) => ({
        minutesAgo: a.minutes_ago, severity: a.severity, node: a.node,
        iface: a.iface, type: a.type, desc: a.descr, duration: a.duration,
        state: a.state, oid: a.oid,
      })),
    };

    if (!raw.nodes.length || !raw.links.length) throw new Error("tablas vacias");

    // Rebuild and mutate window.XCIEN in place
    const built = window.buildXCIEN(raw);
    Object.keys(window.XCIEN).forEach((k) => delete window.XCIEN[k]);
    Object.assign(window.XCIEN, built);
    window.XCIEN_SOURCE = "supabase";
    console.info("[XCIEN] Datos cargados desde Supabase:", raw.nodes.length, "nodos,", raw.alerts.length, "alertas.");
  } catch (err) {
    console.warn("[XCIEN] Error consultando Supabase, fallback a mock local:", err.message);
    window.XCIEN_SOURCE = "local";
  }
})();
