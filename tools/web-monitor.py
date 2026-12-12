#!/usr/bin/env python3
"""Live browser monitor for MAPC 2016 using the exact vector icons & colors from MASSim's 2016 GraphMonitor."""
import glob
import http.server
import json
import os
import re
import sys
import threading
import xml.etree.ElementTree as ET

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
XML_ROOT = sys.argv[2] if len(sys.argv) > 2 else "xmls"
MANAGED = "--managed" in sys.argv[3:]

HTML = """<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8"/>
<title>MAPC 2016 — Monitor Web Oficial</title>
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"/>
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<style>
  * { box-sizing: border-box; font-family: system-ui, -apple-system, sans-serif; }
  body { margin: 0; display: flex; height: 100vh; background: #111827; color: #f3f4f6; }
  #sidebar { width: 330px; padding: 14px; background: #1f2937; overflow-y: auto; border-right: 1px solid #374151; z-index: 1000; }
  #map { flex: 1; height: 100vh; background: #e5e7eb; }
  body.dim-map .leaflet-tile-pane { filter: brightness(0.4) contrast(1.1) saturate(0.7); }
  h1 { font-size: 16px; margin: 0 0 8px; color: #60a5fa; }
  .card { background: #111827; padding: 10px; border-radius: 8px; margin-bottom: 10px; border: 1px solid #374151; font-size: 13px; }
  .step { font-size: 22px; font-weight: 700; color: #34d399; }
  .team-row { display: flex; justify-content: space-between; padding: 4px 0; font-weight: 700; }
  .controls { display: flex; gap: 6px; margin-top: 8px; flex-wrap: wrap; align-items: center; }
  .btn { background: #374151; color: #f9fafb; border: 1px solid #4b5563; border-radius: 6px; padding: 4px 8px; font-size: 11px; cursor: pointer; font-weight: 600; }
  .btn.active { background: #2563eb; border-color: #60a5fa; }
  .btn-stop { width: 100%; background: #dc2626; color: #fff; border: 1px solid #f87171; border-radius: 8px; padding: 9px 12px; font-size: 13px; font-weight: 700; cursor: pointer; margin-bottom: 10px; }
  .btn-stop:hover { background: #b91c1c; }
  .legend-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 6px; font-size: 12px; align-items: center; }
  .leg-item { display: flex; align-items: center; gap: 6px; }
  .ag-list { font-size: 11px; max-height: 38vh; overflow-y: auto; }
  .ag-item { padding: 3px 0; border-bottom: 1px solid #1f2937; display: flex; justify-content: space-between; }
  .pin-wrap { position: relative; pointer-events: auto; }
  .pin-label {
    position: absolute; left: 50%; top: 2px; transform: translateX(-50%);
    background: rgba(17,24,39,0.88); color: #fff; font-weight: 700; font-size: 12px;
    padding: 1px 6px; border-radius: 4px; white-space: nowrap; border: 1px solid rgba(255,255,255,0.5);
  }
  body.hide-labels .pin-label { display: none; }
</style>
</head>
<body class="hide-labels">
<div id="sidebar">
  <h1>MAPC 2016 — Monitor Web</h1>
  <button id="btnStop" class="btn-stop" onclick="stopMonitor()">__STOP_LABEL__</button>
  <div class="card">
    <div id="simName" style="color:#9ca3af;font-size:11px;">Aguardando início da simulação...</div>
    <div class="step">Step: <span id="stepNum">-</span></div>
    <div class="controls">
      <span style="font-size:11px;color:#9ca3af;">Escala:</span>
      <button class="btn" onclick="setScale(1, this)">1x</button>
      <button class="btn active" onclick="setScale(2, this)">2x</button>
      <button class="btn" onclick="setScale(3, this)">3x</button>
      <button class="btn" onclick="setScale(4, this)">4x</button>
    </div>
    <div class="controls">
      <button id="btnLbl" class="btn" onclick="toggleLabels()">Nomes</button>
      <button id="btnDim" class="btn" onclick="toggleDim()">Escurecer Fundo</button>
    </div>
  </div>
  <div class="card">
    <div style="font-size:12px;color:#9ca3af;margin-bottom:4px;">Placar (Dinheiro)</div>
    <div id="teams">Conectando times...</div>
  </div>
  <div class="card">
    <div style="font-size:12px;color:#9ca3af;margin-bottom:6px;">Ícones Oficiais (MASSim 2016)</div>
    <div id="legendBox" class="legend-grid"></div>
  </div>
  <div class="card">
    <div style="font-size:12px;color:#9ca3af;margin-bottom:4px;">Agentes Time A (JaCaMo)</div>
    <div id="agList" class="ag-list"></div>
  </div>
</div>
<div id="map"></div>
<script>
// Exact team colors from massim.competition2015.monitor.Definitions
const TEAM_COLORS = ['#009e73', '#0072b2', '#f0e442', '#cc79a7'];
// Exact facility pin colors from massim.competition2015.monitor.render.FacilitiesRenderer
const FAC_COLORS = { CH: '#00ff00', DU: '#ff0000', SH: '#ff00ff', ST: '#00ffff', WS: '#ffc800' };

let iconScale = 2; // Fixed screen pixel multiplier (stays constant across all zoom levels)
let lastData = null;

function facilitySvg(type, scale) {
  const col = FAC_COLORS[type] || '#3b82f6';
  const w = Math.round(28 * scale), h = Math.round(38 * scale);
  let inner = '';
  if (type === 'CH') {
    inner = `<polygon points="0,-25 0,-20 7,-20 0,-11 0,-16 -7,-16 0,-25" stroke="#000" stroke-width="2" stroke-linejoin="bevel" fill="none"/>`;
  } else if (type === 'DU') {
    inner = `<polygon points="-4,-12 4,-12 5,-13 5,-20 -5,-20 -5,-13 -4,-12" stroke="#000" stroke-width="2" fill="none"/>` +
            `<line x1="-6" y1="-23" x2="6" y2="-23" stroke="#000" stroke-width="2"/>` +
            `<path d="M -2,-24 A 2,2 0 0,1 2,-24" stroke="#000" stroke-width="2" fill="none"/>` +
            `<line x1="-2" y1="-18" x2="-2" y2="-11" stroke="#000" stroke-width="2"/>` +
            `<line x1="2" y1="-18" x2="2" y2="-11" stroke="#000" stroke-width="2"/>`;
  } else if (type === 'SH') {
    inner = `<polygon points="-7,-22 -4,-22 5,-22 3,-15 -2,-15 -4,-22" stroke="#000" stroke-width="2" fill="none"/>` +
            `<circle cx="-2" cy="-13" r="1.3" stroke="#000" stroke-width="2" fill="none"/>` +
            `<circle cx="3" cy="-13" r="1.3" stroke="#000" stroke-width="2" fill="none"/>`;
  } else if (type === 'ST') {
    inner = `<polygon points="-3,-24 3,-24 3,-16 5,-16 0,-11 -5,-16 -3,-16 -3,-24" stroke="#000" stroke-width="2" fill="none"/>`;
  } else if (type === 'WS') {
    inner = `<polygon points="-5,-23 5,-23 6,-19 5,-21 1,-21 1,-12 -1,-12 -1,-21 -5,-21 -5,-23" stroke="#000" stroke-width="2" fill="none"/>`;
  }
  return `<svg width="${w}" height="${h}" viewBox="-14 -32 28 38" style="display:block;overflow:visible">` +
         `<polygon points="-8,-17 0,4 8,-17" fill="#000"/>` +
         `<circle cx="0" cy="-18" r="11" fill="#000"/>` +
         `<polygon points="-5,-17 0,0 5,-17" fill="${col}"/>` +
         `<circle cx="0" cy="-18" r="9" fill="${col}"/>` +
         inner + `</svg>`;
}

// Exact vehicle strokes from massim.competition2015.monitor.render.AgentsRenderer
function vehicleLayer(role, color, w1, w2) {
  const r = (role || '').toLowerCase();
  if (r === 'drone') {
    return `<g stroke="${color}" fill="none">` +
           `<line x1="-9" y1="-9" x2="9" y2="9" stroke-width="${w1}"/>` +
           `<line x1="-9" y1="9" x2="9" y2="-9" stroke-width="${w1}"/>` +
           `<circle cx="-9" cy="-9" r="8" stroke-width="${w2}"/>` +
           `<circle cx="-9" cy="9" r="8" stroke-width="${w2}"/>` +
           `<circle cx="9" cy="-9" r="8" stroke-width="${w2}"/>` +
           `<circle cx="9" cy="9" r="8" stroke-width="${w2}"/></g>`;
  } else if (r === 'truck') {
    return `<g stroke="${color}" fill="none">` +
           `<line x1="-16" y1="0" x2="16" y2="0" stroke-width="${w2}" stroke-linecap="square"/>` +
           `<polyline points="-16,0 -14,-9 -6,-9 -6,0" stroke-width="${w1}" stroke-linecap="round" stroke-linejoin="miter"/>` +
           `<circle cx="-10.5" cy="3.5" r="2.5" stroke-width="${w1}"/>` +
           `<circle cx="12.5" cy="3.5" r="2.5" stroke-width="${w1}"/>` +
           `<rect x="0" y="-10" width="16" height="5" stroke-width="${w1}" fill="${color}"/></g>`;
  } else if (r === 'motorcycle') {
    return `<g stroke="${color}" fill="none">` +
           `<line x1="-13" y1="4" x2="-2" y2="-11" stroke-width="${w1}" stroke-linecap="square"/>` +
           `<line x1="-4" y1="-4" x2="14" y2="-4" stroke-width="${w1}" stroke-linecap="square"/>` +
           `<line x1="-2" y1="2" x2="13" y2="2" stroke-width="${w1}" stroke-linecap="round"/>` +
           `<line x1="-2" y1="1" x2="-6" y2="-4" stroke-width="${w1}" stroke-linecap="round"/>` +
           `<line x1="10" y1="2" x2="5" y2="-3" stroke-width="${w1}" stroke-linecap="round"/>` +
           `<circle cx="-13.5" cy="4.5" r="3.5" stroke-width="${w1}" fill="${color}"/>` +
           `<circle cx="13.5" cy="4.5" r="3.5" stroke-width="${w1}" fill="${color}"/></g>`;
  }
  // Car (default)
  return `<g stroke="${color}" fill="none">` +
         `<line x1="-16" y1="0" x2="16" y2="0" stroke-width="${w2}" stroke-linecap="square"/>` +
         `<line x1="-10" y1="0" x2="-8" y2="-9" stroke-width="${w1}" stroke-linecap="round"/>` +
         `<line x1="10" y1="0" x2="8" y2="-9" stroke-width="${w1}" stroke-linecap="round"/>` +
         `<line x1="-8" y1="-9" x2="8" y2="-9" stroke-width="${w1}" stroke-linecap="round"/>` +
         `<line x1="0" y1="0" x2="0" y2="-9" stroke-width="${w1}"/>` +
         `<circle cx="-10.5" cy="3.5" r="2.5" stroke-width="${w1}"/>` +
         `<circle cx="10.5" cy="3.5" r="2.5" stroke-width="${w1}"/></g>`;
}

function agentSvg(role, color, scale) {
  const s = Math.max(1, scale * 0.65);
  const w = Math.round(48 * s), h = Math.round(44 * s);
  const isDrone = (role || '').toLowerCase() === 'drone';
  const bg = vehicleLayer(role, '#000000', 8, isDrone ? 3 : 12);
  const fg = vehicleLayer(role, color, 4, isDrone ? 1.5 : 8);
  return `<svg width="${w}" height="${h}" viewBox="-24 -22 48 44" style="display:block;overflow:visible">${bg}${fg}</svg>`;
}

function renderLegend() {
  const items = [
    ['CH', 'Charging'], ['SH', 'Shop'], ['WS', 'Workshop'], ['ST', 'Storage'], ['DU', 'Dump']
  ].map(([t, label]) => `<div class="leg-item">${facilitySvg(t, 0.85)}<span>${label}</span></div>`);
  items.push(`<div class="leg-item">${agentSvg('Car', TEAM_COLORS[0], 0.9)}<span>Time A / <b style="color:${TEAM_COLORS[1]}">B</b></span></div>`);
  document.getElementById('legendBox').innerHTML = items.join('');
}
renderLegend();

const map = L.map('map').setView([51.495, -0.115], 13);
L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
  maxZoom: 19, attribution: '&copy; OpenStreetMap'
}).addTo(map);

let facMarkers = {};
let agMarkers = {};
let currentSimulation = null;

function escapeHtml(value) {
  return String(value ?? '').replace(/[&<>"']/g, char => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
  })[char]);
}

function makeFacMarkerIcon(f) {
  const w = Math.round(28 * iconScale), h = Math.round(38 * iconScale);
  const anchorX = Math.round(14 * iconScale), anchorY = Math.round(32 * iconScale);
  return L.divIcon({
    className: '',
    html: `<div class="pin-wrap">${facilitySvg(f.type, iconScale)}<div class="pin-label">${escapeHtml(f.name)}</div></div>`,
    iconSize: [w, h],
    iconAnchor: [anchorX, anchorY]
  });
}

function makeAgMarkerIcon(role, color) {
  const s = Math.max(1, iconScale * 0.65);
  const w = Math.round(48 * s), h = Math.round(44 * s);
  return L.divIcon({
    className: '',
    html: agentSvg(role, color, iconScale),
    iconSize: [w, h],
    iconAnchor: [Math.round(w / 2), Math.round(h / 2)]
  });
}

function setScale(val, btn) {
  iconScale = val;
  document.querySelectorAll('.controls .btn').forEach(b => {
    if (['1x','2x','3x','4x'].includes(b.textContent)) b.classList.remove('active');
  });
  btn.classList.add('active');
  Object.values(facMarkers).forEach(m => map.removeLayer(m));
  Object.values(agMarkers).forEach(m => map.removeLayer(m));
  facMarkers = {};
  agMarkers = {};
  if (lastData) applyState(lastData);
}

function toggleDim() {
  document.body.classList.toggle('dim-map');
  document.getElementById('btnDim').classList.toggle('active');
}
function toggleLabels() {
  document.body.classList.toggle('hide-labels');
  document.getElementById('btnLbl').classList.toggle('active');
}

function applyState(d) {
  document.getElementById('simName').textContent = d.simulation || '';
  document.getElementById('stepNum').textContent = d.step;

  if (currentSimulation !== d.simulation) {
    Object.values(facMarkers).forEach(m => map.removeLayer(m));
    Object.values(agMarkers).forEach(m => map.removeLayer(m));
    facMarkers = {};
    agMarkers = {};
    currentSimulation = d.simulation;
    if (d.bounds) map.fitBounds([[d.bounds[0], d.bounds[1]], [d.bounds[2], d.bounds[3]]]);
  }

  document.getElementById('teams').innerHTML = d.teams.map((t, i) =>
    `<div class="team-row" style="color:${TEAM_COLORS[i] || '#fff'}"><span>Time ${escapeHtml(t.name)}</span><span>$ ${Number(t.money).toLocaleString()}</span></div>`
  ).join('');

  for (const f of d.facilities) {
    if (!facMarkers[f.name]) {
      facMarkers[f.name] = L.marker([f.lat, f.lon], { icon: makeFacMarkerIcon(f), zIndexOffset: 300 }).addTo(map);
    }
    facMarkers[f.name].bindPopup(`<b>${escapeHtml(f.name)}</b> (${escapeHtml(f.type)})<br/><pre style="margin:4px 0;font-size:11px">${escapeHtml(f.info)}</pre>`);
  }

  const teamNames = d.teams.map(t => t.name);
  const rows = [];
  for (const a of d.agents) {
    let tIdx = teamNames.indexOf(a.team);
    if (tIdx < 0) tIdx = a.name.startsWith('a') ? 0 : 1;
    const color = TEAM_COLORS[tIdx % TEAM_COLORS.length];
    if (!agMarkers[a.name]) {
      agMarkers[a.name] = L.marker([a.lat, a.lon], { icon: makeAgMarkerIcon(a.role, color), zIndexOffset: tIdx === 0 ? 700 : 500 }).addTo(map);
    } else {
      agMarkers[a.name].setLatLng([a.lat, a.lon]);
    }
    agMarkers[a.name].bindPopup(
      `<b>${escapeHtml(a.name)}</b> (${escapeHtml(a.role)} — Time ${escapeHtml(a.team)})<br/>` +
      `Ação: <code>${escapeHtml(a.lastAction)}(${escapeHtml(a.lastActionParam)})</code> → ${escapeHtml(a.lastActionResult)}<br/>` +
      `Bateria: ${escapeHtml(a.charge)}/${escapeHtml(a.batteryCapacity)} | Carga: ${escapeHtml(a.load)}/${escapeHtml(a.loadCapacity)}<br/>` +
      `Itens: ${escapeHtml(a.products || 'nenhum')}`
    );
    if (tIdx === 0) {
      rows.push(`<div class="ag-item"><span><b>${escapeHtml(a.name)}</b> (${escapeHtml(a.role)})</span><span>${escapeHtml(a.lastAction)} [${escapeHtml(a.lastActionResult)}] ⚡${escapeHtml(a.charge)}</span></div>`);
    }
  }
  document.getElementById('agList').innerHTML = rows.join('');
}

let stopped = false;

async function stopMonitor() {
  stopped = true;
  const btn = document.getElementById('btnStop');
  btn.disabled = true;
  btn.textContent = 'Solicitando encerramento...';
  try {
    const response = await fetch('/api/stop', { method: 'POST' });
    if (!response.ok) throw new Error(response.statusText);
    btn.textContent = 'Encerramento solicitado. Pode fechar esta aba.';
  } catch (e) {
    stopped = false;
    btn.disabled = false;
    btn.textContent = 'Falha ao encerrar. Tentar novamente.';
  }
}

async function poll() {
  if (stopped) return;
  try {
    const r = await fetch('/api/state', { cache: 'no-store' });
    const d = await r.json();
    if (!d.ready) return;
    lastData = d;
    applyState(d);
  } catch (e) {}
}
setInterval(poll, 700);
poll();
</script>
</body>
</html>
"""


def latest_xml():
    pattern = os.path.join(XML_ROOT, "**", "*_*.xml")
    files = glob.glob(pattern, recursive=True)
    if not files:
        return None

    def step_key(path):
        m = re.search(r"_(\d+)\.xml$", path)
        return (os.path.dirname(path), int(m.group(1)) if m else -1)

    latest_dir = max((os.path.dirname(f) for f in files), key=os.path.getmtime)
    dir_files = [f for f in files if os.path.dirname(f) == latest_dir]
    return max(dir_files, key=step_key)


def parse_state():
    try:
        path = latest_xml()
        if not path:
            return {"ready": False}
        root = ET.parse(path).getroot()
        st = root.find("state")
        if st is None:
            return {"ready": False}
        bounds = [
            float(st.attrib.get("min-lat", 51.46)),
            float(st.attrib.get("min-lon", -0.20)),
            float(st.attrib.get("max-lat", 51.52)),
            float(st.attrib.get("max-lon", -0.03)),
        ]
        facilities = []
        for f in st.findall("./facilities/facility"):
            a = f.attrib
            info = a.get("stock") or a.get("stored") or a.get("capacity") or ""
            facilities.append({
                "name": a.get("name", ""),
                "type": a.get("type", ""),
                "lat": float(a.get("lat", 0)),
                "lon": float(a.get("lon", 0)),
                "info": info,
            })
        agents = []
        for ag in st.findall("./agents/agent"):
            a = ag.attrib
            agents.append({
                "name": a.get("name", ""),
                "team": a.get("team", ""),
                "role": a.get("role", ""),
                "lat": float(a.get("lat", 0)),
                "lon": float(a.get("lon", 0)),
                "charge": a.get("charge", ""),
                "batteryCapacity": a.get("batteryCapacity", ""),
                "load": a.get("load", ""),
                "loadCapacity": a.get("loadCapacity", ""),
                "lastAction": a.get("lastAction", ""),
                "lastActionParam": a.get("lastActionParam", ""),
                "lastActionResult": a.get("lastActionResult", ""),
                "products": a.get("products", ""),
            })
        teams = [
            {"name": t.attrib.get("name", ""), "money": t.attrib.get("money", "0")}
            for t in st.findall("./teams/team")
        ]
        return {
            "ready": True,
            "simulation": st.attrib.get("simulation", ""),
            "step": int(st.attrib.get("step", 0)),
            "bounds": bounds,
            "facilities": facilities,
            "agents": agents,
            "teams": teams,
        }
    except (OSError, ET.ParseError, ValueError):
        return {"ready": False}


SERVER = None


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return

    def do_POST(self):
        if self.path == "/api/stop":
            origin = self.headers.get("Origin")
            if origin and origin not in {f"http://127.0.0.1:{PORT}", f"http://localhost:{PORT}"}:
                self.send_error(403)
                return
            body = b'{"stopped":true}'
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.end_headers()
            self.wfile.write(body)
            threading.Thread(target=SERVER.shutdown, daemon=True).start()
        else:
            self.send_response(404)
            self.end_headers()

    def do_GET(self):
        if self.path == "/api/state":
            payload = json.dumps(parse_state()).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.end_headers()
            self.wfile.write(payload)
        elif self.path == "/":
            stop_label = "⏹ Encerrar e Limpar Tudo" if MANAGED else "Fechar monitor"
            body = HTML.replace("__STOP_LABEL__", stop_label).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_error(404)


if __name__ == "__main__":
    SERVER = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    SERVER.serve_forever()
