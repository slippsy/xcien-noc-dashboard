# XCIEN NOC Dashboard · Saltillo

Dashboard del NOC para el anillo metropolitano de fibra de XCIEN (reto TC3003B).
App estatica de React (sin build) lista para deploy en Vercel, con base de datos
en Supabase y fallback automatico a datos mock locales.

## Como funciona

- `data.js` define los datos crudos por defecto (`window.XCIEN_DEFAULTS`) y un
  builder (`window.buildXCIEN`) que deriva todo el modelo del dashboard
  (series de tiempo, interfaces, hilos de fibra, KPIs, etc).
- `config.js` guarda la URL y la anon key de Supabase.
- `db.js` consulta las 5 tablas (`nodes`, `ring_links`, `isps`, `vrfs`, `alerts`)
  via la API REST de Supabase y reconstruye el modelo con esos datos.
  Si no hay config o falla la consulta, la app sigue con los datos mock.
- El footer del sidebar muestra la fuente activa: `DB: Supabase (live)` o
  `DB: Mock local`, para que en la demo se vea que la base de datos funciona.

## Paso 1 · Base de datos (Supabase, ~3 min)

1. Entra a https://supabase.com y crea un proyecto nuevo (plan free).
2. Ve a **SQL Editor → New query**, pega el contenido COMPLETO de
   `supabase/schema.sql` y dale **Run**. Eso crea las 5 tablas, las llena
   con los datos del anillo y deja lectura publica (solo SELECT).
3. Ve a **Project Settings → Data API** y copia:
   - **Project URL** (algo como `https://abcd1234.supabase.co`)
   - **anon public** key
4. Pega los dos valores en `config.js`:

```js
window.XCIEN_CONFIG = {
  SUPABASE_URL: "https://abcd1234.supabase.co",
  SUPABASE_ANON_KEY: "eyJ...",
};
```

Nota: la anon key es segura de exponer en el frontend. Las tablas tienen RLS
activado y solo permiten SELECT; nadie puede escribir sin la service key.

## Paso 2 · Deploy en Vercel (~2 min)

Opcion A, con GitHub (recomendada):

1. Sube esta carpeta a un repo de GitHub.
2. En https://vercel.com → **Add New → Project** → importa el repo.
3. Framework Preset: **Other**. No pongas build command ni output directory
   (es un sitio estatico, Vercel sirve `index.html` directo). Deploy.

Opcion B, con CLI (sin GitHub):

```bash
cd xcien-noc-dashboard
npx vercel        # login con tu cuenta, acepta defaults
npx vercel --prod # deploy a produccion
```

## Probar local

No necesita servidor especial, pero por CORS conviene servirlo:

```bash
cd xcien-noc-dashboard
python3 -m http.server 8000
# abre http://localhost:8000
```

## Editar los datos en vivo

Cualquier cambio en las tablas de Supabase (Table Editor) se refleja al
recargar la pagina. Por ejemplo, sube `util` de un enlace en `ring_links`
a 90 y veras el enlace en rojo y el anillo en estado PROTECTED. O inserta
una fila en `alerts` y aparece en el feed del NOC. Buen truco para la demo.

## Estructura

```
index.html              entrada (carga config -> data -> db -> screens -> app)
config.js               credenciales de Supabase (rellenar)
data.js                 datos default + builder del modelo
db.js                   loader de Supabase con fallback a mock
app.jsx                 shell, sidebar, filtros globales
charts.jsx              componentes de graficas
styles.css              estilos
screens/                las 9 pantallas del NOC
supabase/schema.sql     script unico: tablas + seed + politicas RLS
```
