-- ════════════════════════════════════════════════════════════════════════════
-- XCIEN NOC Dashboard · Supabase schema + seed
-- Pegar COMPLETO en: Supabase → SQL Editor → New query → Run
-- Crea las 5 tablas, las llena con los datos del anillo de Saltillo y deja
-- lectura publica (solo SELECT) para que el frontend consuma via REST.
-- ════════════════════════════════════════════════════════════════════════════

-- Limpieza por si se corre dos veces
drop table if exists public.alerts;
drop table if exists public.ring_links;
drop table if exists public.isps;
drop table if exists public.vrfs;
drop table if exists public.nodes;

-- ─── Nodos del anillo (PoPs) ─────────────────────────────────────────────────
create table public.nodes (
  id         text primary key,
  lat        double precision not null,
  lon        double precision not null,
  location   text not null,
  clients    int not null,
  region     text not null,
  sort_order int not null
);

insert into public.nodes (id, lat, lon, location, clients, region, sort_order) values
  ('RB3', 25.4413, -100.9447, 'Saltillo Oriente',   312, 'Saltillo Oriente', 1),
  ('RB4', 25.4140, -101.0152, 'Zona Centro',        198, 'Saltillo Centro',  2),
  ('RB5', 25.5516, -100.9335, 'Ramos Arizpe Norte', 145, 'Ramos Arizpe',     3),
  ('RB6', 25.4559, -100.9923, 'Paso de Flores',     421, 'Saltillo Centro',  4),
  ('RB7', 25.4072, -100.9867, 'Saltillo Sur',       268, 'Saltillo Sur',     5),
  ('RB8', 25.5161, -100.9205, 'El Cortijo',         134, 'Ramos Arizpe',     6),
  ('RB9', 25.4612, -100.8976, 'Arteaga',             87, 'Saltillo Oriente', 7);

-- ─── Enlaces troncales del anillo ────────────────────────────────────────────
create table public.ring_links (
  id       serial primary key,
  a        text not null references public.nodes(id),
  b        text not null references public.nodes(id),
  km       numeric not null,
  capacity int not null,          -- Mbps
  util     int not null,          -- % utilizacion
  latency  numeric not null,      -- ms
  loss     numeric not null       -- % perdida
);

insert into public.ring_links (a, b, km, capacity, util, latency, loss) values
  ('RB6', 'RB5', 6.0, 10000, 49, 2.1, 0.00),
  ('RB5', 'RB8', 4.2, 10000, 38, 1.8, 0.00),
  ('RB8', 'RB9', 6.5, 10000, 52, 2.3, 0.00),
  ('RB9', 'RB3', 5.2, 10000, 41, 2.0, 0.00),
  ('RB3', 'RB7', 5.7, 10000, 67, 2.2, 0.00),
  ('RB7', 'RB4', 3.0, 10000, 84, 1.5, 0.04),
  ('RB4', 'RB6', 5.2, 10000, 73, 2.1, 0.00);

-- ─── Salidas a Internet ──────────────────────────────────────────────────────
create table public.isps (
  id          text primary key,
  name        text not null,
  ip          text not null,
  capacity    int not null,       -- Gbps
  util_peak   int not null,
  latency     numeric not null,
  packet_loss numeric not null,
  attached_to text not null references public.nodes(id),
  status      text not null default 'up'
);

insert into public.isps (id, name, ip, capacity, util_peak, latency, packet_loss, attached_to, status) values
  ('ISP0', 'Telmex Carrier Transit',  '200.0.0.1/30', 50, 42,  7.8, 0.00, 'RB6', 'up'),
  ('ISP1', 'Cogent Communications',   '200.0.0.5/30', 50, 68, 11.4, 0.05, 'RB6', 'up');

-- ─── VRFs (segmentacion logica) ──────────────────────────────────────────────
create table public.vrfs (
  id         text primary key,
  name       text not null,
  color      text not null,
  rd         text not null,
  rt         text not null,
  vlan_range text not null,
  clients    int not null,
  traffic    numeric not null,    -- Gbps
  ip_range   text not null,
  priority   text not null,
  sort_order int not null
);

insert into public.vrfs (id, name, color, rd, rt, vlan_range, clients, traffic, ip_range, priority, sort_order) values
  ('RED',   'Corporativo / Empresarial',    '#FF5252', '65000:10', '65000:10', '100-199',  142, 22.4, '10.10.0.0/16', 'Alta (QoS Class 1)',      1),
  ('GREEN', 'PyME / Operaciones',           '#00C853', '65000:20', '65000:20', '200-299', 1023, 41.8, '10.20.0.0/16', 'Media (QoS Class 2)',     2),
  ('BLUE',  'Micro / Residencial-negocio',  '#448AFF', '65000:30', '65000:30', '300-399',  400, 11.2, '10.30.0.0/16', 'Baja (QoS Best Effort)',  3);

-- ─── Alertas NOC ─────────────────────────────────────────────────────────────
-- minutes_ago = hace cuantos minutos ocurrio (el frontend calcula el timestamp,
-- asi las alertas siempre se ven recientes en la demo)
create table public.alerts (
  id          serial primary key,
  minutes_ago int not null,
  severity    text not null check (severity in ('critical','warning','info')),
  node        text not null,
  iface       text,
  type        text not null,
  descr       text not null,
  duration    text,
  state       text not null check (state in ('active','resolved')),
  oid         text
);

insert into public.alerts (minutes_ago, severity, node, iface, type, descr, duration, state, oid) values
  (   4, 'critical', 'RB7',  'TenGig0/1', 'Saturación',          'Enlace RB7→RB4 superó umbral crítico de utilización: 84% (>85%)',        '4m',     'active',   '1.3.6.1.2.1.2.2.1.16.2'),
  (  12, 'warning',  'RB4',  'TenGig0/0', 'Saturación',          'Enlace RB4→RB6 en alerta de utilización: 73% (>70%)',                    '12m',    'active',   '1.3.6.1.2.1.2.2.1.10.1'),
  (  25, 'critical', 'RB5',  'FO-08',     'Fibra Degradada',     'Atenuación óptica severa en hilo FO-08 (CWDM): 5.4 dB (>3.0 dB)',        '25m',    'active',   '1.3.6.1.4.1.28282.1.1.3.0'),
  (  38, 'warning',  'ISP1', '—',         'Latencia',            'ISP1 (Cogent) latencia pico 11.4ms (>10ms)',                             '38m',    'active',   '1.3.6.1.2.1.2.2.1.8.2'),
  (  52, 'warning',  'RB7',  'FO-05',     'Fibra Degradada',     'Atenuación óptica en hilo FO-05 (CWDM): 3.8 dB (>3.0 dB)',               '52m',    'active',   '—'),
  ( 120, 'critical', 'RB3',  'SW-RB3',    'Temperatura Crítica', 'Switch SW-RB3 temperatura alcanzó 48°C (Umbral 45°C)',                   '2h',     'active',   '1.3.6.1.4.1.19318.1.1.3.0'),
  ( 130, 'warning',  'RB3',  'Gig1/3',    'Enlace Caído',        'Interfaz Gig1/3 (GPON Backup) en estado DOWN',                           '2h 10m', 'active',   '1.3.6.1.2.1.2.2.1.8.11'),
  ( 240, 'info',     'RB6',  '—',         'Redundancia',         'Anillo G.8032 en estado PROTECTED debido a re-ruteo',                    '4h',     'active',   '1.3.6.1.4.1.28282.1.2.1'),
  ( 360, 'warning',  'RB8',  'TenGig0/1', 'Errores CRC',         'Errores CRC entrantes detectados (12 errores en 5m)',                    '1h 22m', 'resolved', '1.3.6.1.2.1.2.2.1.14.2'),
  ( 480, 'critical', 'RB5',  'TenGig0/0', 'Flap',                'Interface flapping (3 eventos down/up en 2 min)',                        '—',      'resolved', '1.3.6.1.2.1.2.2.1.8.1'),
  (1080, 'info',     'RB6',  '—',         'Config',              'Configuración guardada en RAX-RB6 por admin@xcien',                      '—',      'resolved', '1.3.6.1.4.1.28282.1.3.0');

-- ─── Seguridad: lectura publica, escritura solo con service key ─────────────
alter table public.nodes      enable row level security;
alter table public.ring_links enable row level security;
alter table public.isps       enable row level security;
alter table public.vrfs       enable row level security;
alter table public.alerts     enable row level security;

create policy "lectura publica" on public.nodes      for select using (true);
create policy "lectura publica" on public.ring_links for select using (true);
create policy "lectura publica" on public.isps       for select using (true);
create policy "lectura publica" on public.vrfs       for select using (true);
create policy "lectura publica" on public.alerts     for select using (true);

-- Listo. Verifica con:
-- select * from nodes; select * from ring_links; select * from alerts;
