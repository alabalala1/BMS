// Full offline-first Single Page Application for the local web dashboard.
// Everything (CSS + JS) is embedded so it works with ZERO internet access.
// Served from ApiRouter._serveWebUI. No external CDN / no asset files.
const String webDashboardHtml = r'''
<!DOCTYPE html>
<html dir="rtl" lang="ar">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>My BMS — لوحة التحكم</title>
<style>
  :root{
    /* Material Design Light */
    --bg:#FAFAFA; --text:#202124; --muted:#5F6368;
    --accent:#1A73E8; --accent2:#174EA6;
    --green:#188038; --greenBg:rgba(24,128,56,0.1); 
    --red:#D93025; --redBg:rgba(217,48,37,0.1);
    --amber:#F9AB00; 
    
    /* Material Shadows & Borders */
    --surface: #FFFFFF;
    --border: #DADCE0;
    --md-shadow-1: 0 1px 2px 0 rgba(60,64,67,0.3), 0 1px 3px 1px rgba(60,64,67,0.15);
    --md-shadow-2: 0 4px 6px -1px rgba(0,0,0,0.1), 0 2px 4px -1px rgba(0,0,0,0.06);
    --radius: 8px; /* Standard material radius */
  }

  [data-theme="dark"] {
    --bg:#121212; --text:#E8EAED; --muted:#9AA0A6;
    --accent:#8AB4F8; --accent2:#aecbfa;
    --green:#81C995; --greenBg:rgba(129,201,149,0.15);
    --red:#F28B82; --redBg:rgba(242,139,130,0.15);
    --amber:#FDD663;
    --surface: #1E1E1E;
    --border: #3C4043;
    --md-shadow-1: 0 1px 2px 0 rgba(0,0,0,0.3), 0 1px 3px 1px rgba(0,0,0,0.15);
    --md-shadow-2: 0 4px 6px -1px rgba(0,0,0,0.3);
  }

  *{box-sizing:border-box;margin:0;padding:0}
  body{font-family:'Segoe UI',Roboto,Helvetica,Arial,sans-serif;background:var(--bg);color:var(--text);min-height:100vh;transition:background 0.3s, color 0.3s}
  .app{display:flex;min-height:100vh}
  /* ---------- Sidebar ---------- */
  .sidebar{width:260px;background:var(--surface);border-right:1px solid var(--border);
           display:flex;flex-direction:column;position:fixed;top:0;right:0;bottom:0;z-index:20; transition:background 0.3s}
  .brand{padding:22px 18px;font-size:20px;font-weight:700;color:var(--accent);
         border-bottom:1px solid var(--border);display:flex;align-items:center;gap:10px}
  .brand .dot{width:10px;height:10px;border-radius:50%;background:var(--accent);}
  .nav{flex:1;overflow-y:auto;padding:12px 10px}
  .nav a{display:flex;align-items:center;gap:12px;padding:12px 14px;border-radius:var(--radius);color:var(--muted);
         cursor:pointer;font-size:15px;margin-bottom:8px;transition:.2s;user-select:none; font-weight:500;}
  .nav a:hover{background:rgba(26,115,232,0.08); color:var(--accent)}
  .nav a.active{background:rgba(26,115,232,0.12); color:var(--accent); font-weight:600}
  .nav a .ico{width:22px;text-align:center;font-size:18px}
  .sidebar-foot{padding:12px 18px;font-size:12px;color:var(--muted);border-top:1px solid var(--border)}
  /* ---------- Main ---------- */
  .main{margin-right:260px;flex:1;padding:26px 30px;max-width:100%}
  .topbar{display:flex;align-items:center;justify-content:space-between;margin-bottom:22px;flex-wrap:wrap;gap:12px}
  .topbar-right {display:flex; align-items:center; gap: 16px;}
  .topbar h1{font-size:24px;font-weight:400}
  .topbar .sub{color:var(--muted);font-size:13px;margin-top:2px}
  /* Theme Toggle */
  .theme-toggle {background:transparent; border:1px solid var(--border); width:42px; height:42px; border-radius:50%; cursor:pointer; font-size:18px; color:var(--text); transition:0.2s; display:flex; align-items:center; justify-content:center;}
  .theme-toggle:hover {background:rgba(0,0,0,0.04);}
  /* Buttons */
  .btn{background:var(--accent);color:#fff;border:none;padding:10px 20px;border-radius:var(--radius);cursor:pointer;
       font-size:14px;font-weight:500;transition:.2s;display:inline-flex;align-items:center;gap:8px;
       box-shadow: var(--md-shadow-1);}
  .btn:hover{background:var(--accent2); box-shadow: var(--md-shadow-2);}
  .btn:active{box-shadow: var(--md-shadow-1); transform:translateY(1px);}
  .btn.primary{background:var(--accent);}
  .btn.danger{background:var(--red);}
  .btn.danger:hover{background:#b71c1c;}
  .btn.ghost{background:transparent; box-shadow:none; color:var(--accent); border:1px solid transparent;}
  .btn.ghost:hover{background:rgba(26,115,232,0.04); box-shadow:none;}
  .btn.sm{padding:6px 12px;font-size:13px}
  /* ---------- View ---------- */
  .view{display:none}
  .view.active{display:block;animation:fade .2s}
  @keyframes fade{from{opacity:0;transform:translateY(6px)}to{opacity:1;transform:none}}
  /* ---------- Stat cards ---------- */
  .stats{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:20px;margin-bottom:20px}
  .stat{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);padding:22px 20px;box-shadow:var(--md-shadow-1); transition:0.2s;}
  .stat:hover{box-shadow:var(--md-shadow-2);}
  .stat .lbl{color:var(--muted);font-size:13px;margin-bottom:10px; font-weight:500}
  .stat .val{font-size:28px;font-weight:400; color:var(--text)}
  .stat .ico{float:left;font-size:24px;opacity:.8}
  .stat.pos .val{color:var(--green)}
  .stat.neg .val{color:var(--red)}
  /* ---------- Card / Table ---------- */
  .card{background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);box-shadow:var(--md-shadow-1);overflow:hidden;margin-bottom:22px}
  .card-h{padding:20px 24px;display:flex;align-items:center;justify-content:space-between;
          border-bottom:1px solid var(--border);gap:12px;flex-wrap:wrap}
  .card-h h2{font-size:18px;font-weight:500}
  .table-wrap{max-height:62vh;overflow:auto}
  table{width:100%;border-collapse:collapse;font-size:14px}
  thead th{position:sticky;top:0;background:var(--surface);color:var(--muted);font-weight:600;text-align:right;
           padding:14px 16px;white-space:nowrap;border-bottom:2px solid var(--border);cursor:pointer;}
  thead th:hover{color:var(--text)}
  tbody td{padding:13px 16px;border-bottom:1px solid var(--border);vertical-align:top}
  tbody tr{transition:background 0.2s}
  tbody tr:hover{background:rgba(0,0,0,0.03)}
  tbody tr:last-child td{border-bottom:none}
  .muted{color:var(--muted)}
  .pill{display:inline-block;padding:4px 10px;border-radius:16px;font-size:12px;font-weight:600; border:1px solid var(--border); background:var(--surface)}
  .pill.lead,.pill.draft,.pill.unpaid{color:var(--amber); border-color:var(--amber)}
  .pill.active,.pill.sent,.pill.partially_paid{color:var(--accent); border-color:var(--accent)}
  .pill.completed,.pill.accepted,.pill.paid{color:var(--green); border-color:var(--green)}
  .pill.cancelled,.pill.rejected{color:var(--red); border-color:var(--red)}
  .pill.deposit{color:var(--green); border-color:var(--green)}
  .pill.withdrawal{color:var(--red); border-color:var(--red)}
  .empty{padding:50px 20px;text-align:center;color:var(--muted)}
  .empty .big{font-size:46px;opacity:.5;margin-bottom:12px}
  .row-actions{display:flex;gap:8px;white-space:nowrap}
  .search{background:transparent;border:1px solid var(--border);color:var(--text);
          padding:10px 14px;border-radius:var(--radius);font-size:14px;width:240px;max-width:100%;transition:0.2s}
  .search:focus{outline:none;border-color:var(--accent);box-shadow:inset 0 0 0 1px var(--accent);}
  /* ---------- Modal ---------- */
  .overlay{position:fixed;inset:0;background:rgba(0,0,0,.5);display:none;align-items:flex-start;
           justify-content:center;z-index:50;padding:40px 16px;overflow-y:auto; backdrop-filter:blur(2px)}
  .overlay.show{display:flex}
  .modal{background:var(--surface);border-radius:var(--radius);width:100%;max-width:560px;
         box-shadow:var(--md-shadow-2);animation:fade .2s}
  .modal.wide{max-width:960px}
  .modal-h{padding:20px 24px;border-bottom:1px solid var(--border);display:flex;justify-content:space-between;align-items:center}
  .modal-h h3{font-size:18px; font-weight:500}
  .modal-h .x{cursor:pointer;font-size:24px;color:var(--muted);background:none;border:none;line-height:1; transition:0.2s}
  .modal-h .x:hover{color:var(--text);}
  .modal-b{padding:24px;max-height:65vh;overflow-y:auto}
  .field{margin-bottom:18px}
  .field label{display:block;font-size:13px;color:var(--muted);margin-bottom:6px; font-weight:500}
  .field label .req{color:var(--red)}
  input,select,textarea{width:100%;padding:10px 14px;border-radius:var(--radius);border:1px solid var(--border);
                        background:transparent;color:var(--text);font-size:14px;font-family:inherit;transition:0.2s}
  input:focus,select:focus,textarea:focus{outline:none;border-color:var(--accent);box-shadow:inset 0 0 0 1px var(--accent);}
  textarea{resize:vertical;min-height:80px}
  .grid2{display:grid;grid-template-columns:1fr 1fr;gap:16px}
  .seg{display:flex;gap:8px;background:var(--bg);border-radius:var(--radius);padding:4px; border:1px solid var(--border)}
  .seg button{flex:1;padding:8px;border:none;border-radius:calc(var(--radius) - 2px);background:transparent;color:var(--muted);
              cursor:pointer;font-weight:500;font-size:14px;transition:0.2s}
  .seg button.on{background:var(--surface);color:var(--accent);box-shadow:var(--md-shadow-1);}
  /* ---------- Workspace ---------- */
  .ws-tabs { display:flex; gap:10px; border-bottom:1px solid var(--border); margin-bottom:20px; overflow-x:auto; padding-bottom:0; }
  .ws-tab { padding:12px 18px; font-weight:500; color:var(--muted); cursor:pointer; border-bottom:3px solid transparent; transition:0.2s; white-space:nowrap; }
  .ws-tab:hover { color:var(--text); background:rgba(0,0,0,0.02); border-radius:var(--radius) var(--radius) 0 0; }
  .ws-tab.active { color:var(--accent); border-bottom-color:var(--accent); font-weight:600;}
  /* ---------- Line items ---------- */
  .items{margin-top:10px}
  .item-row{display:grid;grid-template-columns:3fr 1fr 1fr 1fr 38px;gap:10px;margin-bottom:10px;align-items:center}
  .item-row input{padding:10px 12px;font-size:13px}
  .item-x{background:var(--bg);color:var(--red);border:none;border-radius:10px;cursor:pointer;font-size:16px;height:40px;box-shadow:var(--out-shadow-sm);transition:0.2s}
  .item-x:hover{box-shadow:var(--hover-shadow)}
  .item-x:active{box-shadow:var(--in-shadow-sm)}
  .total-line{display:flex;justify-content:space-between;padding:10px 4px;font-size:15px;font-weight:600}
  .total-line.grand{border-top:1px solid var(--border);margin-top:10px;padding-top:16px;font-weight:800;font-size:20px;color:var(--accent)}
  .modal-f{padding:20px 26px;border-top:1px solid var(--border);display:flex;justify-content:flex-end;gap:12px}
  /* ---------- Toast ---------- */
  #toasts{position:fixed;bottom:28px;left:28px;z-index:90;display:flex;flex-direction:column;gap:12px}
  .toast{background:var(--bg); border-right:4px solid var(--accent);
         padding:16px 20px;border-radius:14px;box-shadow:var(--out-shadow);
         min-width:260px;animation:fade .2s;font-size:14px;font-weight:600}
  .toast.ok{border-right-color:var(--green)}
  .toast.err{border-right-color:var(--red)}
  .spinner{display:inline-block;width:20px;height:20px;border:3px solid var(--border);
           border-top-color:var(--accent);border-radius:50%;animation:spin .8s linear infinite;vertical-align:middle}
  @keyframes spin{to{transform:rotate(360deg)}}
  .loading-cell{padding:40px;text-align:center;color:var(--muted);font-weight:600}
  @media(max-width:720px){
    .sidebar{position:fixed;transform:translateX(100%);transition:.3s}
    .sidebar.open{transform:none}
    .main{margin-right:0;padding:20px 16px}
    .menu-btn{display:inline-flex !important}
    .grid2{grid-template-columns:1fr}
    .item-row{grid-template-columns:1fr 1fr;gap:8px}
    .search{width:160px}
  }
  .menu-btn{display:none;background:var(--bg);border:none;color:var(--text);
            padding:10px 14px;border-radius:12px;cursor:pointer;box-shadow:var(--out-shadow-sm)}
  .menu-btn:active{box-shadow:var(--in-shadow-sm)}
</style>
</head>
<body>
<div class="app">
  <!-- Sidebar -->
  <aside class="sidebar" id="sidebar">
    <div class="brand"><span class="dot"></span> My BMS</div>
    <nav class="nav" id="nav">
      <a data-view="dashboard"><span class="ico">▦</span> الرئيسية</a>
      <a data-view="clients"><span class="ico">👤</span> العملاء</a>
      <a data-view="projects"><span class="ico">📁</span> المشاريع</a>
      <a data-view="quotations"><span class="ico">📝</span> عروض الأسعار</a>
      <a data-view="invoices"><span class="ico">🧾</span> الفواتير</a>
      <a data-view="treasury"><span class="ico">💰</span> الخزينة</a>
      <a data-view="catalog"><span class="ico">📦</span> الكتالوج</a>
      <a data-view="memos"><span class="ico">🗒️</span> المذكرات</a>
    </nav>
    <div class="sidebar-foot">لوحة تحكم محلية · تعمل بدون إنترنت</div>
  </aside>

  <!-- Main -->
  <main class="main">
    <div class="topbar">
      <div class="topbar-right">
        <button class="menu-btn" onclick="toggleMenu()">☰</button>
        <div>
          <h1 id="pageTitle">الرئيسية</h1>
          <div class="sub" id="pageSub">نظرة عامة على النظام</div>
        </div>
      </div>
      <div style="display:flex; align-items:center; gap:16px;">
        <div id="topActions"></div>
        <button class="theme-toggle" onclick="toggleTheme()" title="تبديل المظهر">🌓</button>
      </div>
    </div>

    <!-- DASHBOARD -->
    <section class="view active" id="view-dashboard">
      <div class="stats" id="stats"></div>
      <div class="loading-cell" id="dashLoading"><span class="spinner"></span> جارٍ تحميل الإحصائيات…</div>
    </section>

    <!-- CLIENTS -->
    <section class="view" id="view-clients">
      <div class="card"><div class="card-h"><h2>العملاء</h2>
        <div style="display:flex;gap:12px;align-items:center;flex-wrap:wrap">
          <select id="filterClientsDebt" class="search" style="width:auto" onchange="renderClients()">
            <option value="all">كل العملاء</option>
            <option value="debt">عليهم متبقيات (ديون)</option>
            <option value="no_debt">ليس عليهم متبقيات</option>
          </select>
          <input class="search" id="searchClients" placeholder="بحث بالاسم، الجوال، الشركة…" oninput="renderClients()">
        </div>
      </div><div class="table-wrap"><table id="tblClients"></table></div></div>
    </section>

    <!-- PROJECTS -->
    <section class="view" id="view-projects">
      <div class="card"><div class="card-h"><h2>المشاريع</h2>
        <input class="search" id="searchProjects" placeholder="بحث…" oninput="renderProjects()">
      </div><div class="table-wrap"><table id="tblProjects"></table></div></div>
    </section>

    <!-- PROJECT WORKSPACE -->
    <section class="view" id="view-project-workspace">
      <div id="wsHeader"></div>
      <div class="ws-tabs" id="wsTabs"></div>
      <div id="wsContent"></div>
    </section>

    <!-- QUOTATIONS -->
    <section class="view" id="view-quotations">
      <div class="card"><div class="card-h"><h2>عروض الأسعار</h2>
        <input class="search" id="searchQuotes" placeholder="بحث…" oninput="renderQuotes()">
      </div><div class="table-wrap"><table id="tblQuotes"></table></div></div>
    </section>

    <!-- INVOICES -->
    <section class="view" id="view-invoices">
      <div class="card"><div class="card-h"><h2>الفواتير</h2>
        <input class="search" id="searchInvoices" placeholder="بحث…" oninput="renderInvoices()">
      </div><div class="table-wrap"><table id="tblInvoices"></table></div></div>
    </section>

    <!-- TREASURY -->
    <section class="view" id="view-treasury">
      <div class="stats" id="treasuryStats" style="margin-bottom:18px"></div>
      <div class="card"><div class="card-h"><h2>حركة الخزينة</h2>
        <input class="search" id="searchTreasury" placeholder="بحث…" oninput="renderTreasury()">
      </div><div class="table-wrap"><table id="tblTreasury"></table></div></div>
    </section>

    <!-- CATALOG -->
    <section class="view" id="view-catalog">
      <div class="card"><div class="card-h"><h2>الكتالوج المخزني</h2>
        <input class="search" id="searchCatalog" placeholder="بحث…" oninput="renderCatalog()">
      </div><div class="table-wrap"><table id="tblCatalog"></table></div></div>
    </section>

    <!-- MEMOS -->
    <section class="view" id="view-memos">
      <div class="card"><div class="card-h"><h2>المذكرات العامة</h2>
        <input class="search" id="searchMemos" placeholder="بحث…" oninput="renderMemos()">
      </div><div class="table-wrap"><table id="tblMemos"></table></div></div>
    </section>
  </main>
</div>

<!-- Modal host -->
<div class="overlay" id="overlay" onclick="if(event.target===this)closeModal()">
  <div class="modal" id="modal">
    <div class="modal-h"><h3 id="modalTitle"></h3><button class="x" onclick="closeModal()">✕</button></div>
    <div class="modal-b" id="modalBody"></div>
    <div class="modal-f" id="modalFoot"></div>
  </div>
</div>
<div id="toasts"></div>

<script>
/* ============================ Helpers ============================ */
const $ = (s,r=document)=>r.querySelector(s);
const $$ = (s,r=document)=>[...r.querySelectorAll(s)];
const esc = (v)=> (v==null?'':String(v)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
function num(v){ const n=Number(v); return isNaN(n)?0:n; }
function money(v){ return num(v).toLocaleString('en-US',{minimumFractionDigits:2,maximumFractionDigits:2}); }
function shortDate(v){ if(!v) return '<span class="muted">—</span>'; const d=new Date(v); if(isNaN(d)) return esc(v);
  return d.toLocaleDateString('en-GB')+' <span class="muted">'+d.toLocaleTimeString('en-GB',{hour:'2-digit',minute:'2-digit'})+'</span>'; }

async function api(path, opts){
  try{
    let token = sessionStorage.getItem('bmsAccessToken');
    if(!token){
      token = window.prompt('أدخل رمز الوصول الظاهر في إعدادات التطبيق:');
      if(!token) throw new Error('يلزم إدخال رمز الوصول لفتح بيانات النظام');
      sessionStorage.setItem('bmsAccessToken', token.trim());
      token = token.trim();
    }
    const requestOptions = opts||{};
    requestOptions.headers = Object.assign({}, requestOptions.headers||{}, { 'Authorization': 'Bearer '+token });
    const res = await fetch(path, requestOptions);
    const txt = await res.text();
    let data; try{ data = txt? JSON.parse(txt): null; }catch(_){ data = txt; }
    if(res.status===401){ sessionStorage.removeItem('bmsAccessToken'); throw new Error('رمز الوصول غير صحيح؛ حدّث الصفحة وأدخل الرمز مجدداً'); }
    if(!res.ok){ throw new Error((data&&data.error)?data.error:('HTTP '+res.status)); }
    return data;
  }catch(e){ throw e; }
}
async function postJSON(path, body){
  return api(path,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
}
async function del(path){ return api(path,{method:'DELETE'}); }

function toast(msg, type){
  const t=document.createElement('div'); t.className='toast '+(type||'');
  t.textContent=msg; $('#toasts').appendChild(t);
  setTimeout(()=>{ t.style.opacity='0'; t.style.transition='.3s'; setTimeout(()=>t.remove(),300); },3200);
}
function loading(el,colspan,msg){ el.innerHTML='<tbody><tr><td class="loading-cell" colspan="'+colspan+'"><span class="spinner"></span> '+(msg||'جارٍ التحميل…')+'</td></tr></tbody>'; }
function emptyTable(el,colspan,msg){ el.innerHTML='<tbody><tr><td class="empty" colspan="'+colspan+'"><div class="big">📭</div>'+(msg||'لا توجد بيانات')+'</td></tr></tbody>'; }

/* ============================ Cache ============================ */
const D={ clients:[], projects:[], quotes:[], invoices:[], treasury:[], catalog:[], memos:[] };

/* ============================ Navigation ============================ */
const TITLES={
  dashboard:['الرئيسية','نظرة عامة على النظام'],
  clients:['العملاء','إدارة بيانات العملاء'],
  projects:['المشاريع','متابعة المشاريع'],
  quotations:['عروض الأسعار','عروض الأسعار المقدمة'],
  invoices:['الفواتير','الفواتير والمدفوعات'],
  treasury:['الخزينة','الإيداعات والمصروفات'],
  catalog:['الكتالوج','المواد والأصناف'],
  memos:['المذكرات','المذكرات العامة']
};
const ADD_BTN={
  clients:['+ عميل جديد','openClient()'],
  projects:['+ مشروع جديد','openProject()'],
  quotations:['+ عرض سعر جديد','openQuote()'],
  invoices:['+ فاتورة جديدة','openInvoice()'],
  treasury:['+ حركة خزينة','openTreasury()'],
  catalog:['+ مادة جديدة','openCatalog()'],
  memos:['+ مذكرة جديدة','openMemo()']
};
function setTopActions(view){
  const a=ADD_BTN[view]; $('#topActions').innerHTML = a? `<button class="btn" onclick="${a[1]}">${a[0]}</button>`:'';
}
function toggleMenu(){ $('#sidebar').classList.toggle('open'); }
function showView(view){
  $$('.view').forEach(v=>v.classList.remove('active'));
  $('#view-'+view).classList.add('active');
  $$('#nav a').forEach(a=>a.classList.toggle('active', a.dataset.view===view));
  const t=TITLES[view]; if(t){ $('#pageTitle').textContent=t[0]; $('#pageSub').textContent=t[1]; }
  setTopActions(view);
  if(window.innerWidth<720) $('#sidebar').classList.remove('open');
  lazyLoad(view);
}
$$('#nav a').forEach(a=> a.addEventListener('click',()=> showView(a.dataset.view)) );

/* lazy loaders */
async function lazyLoad(view){
  if(view==='dashboard') return loadDashboard();
  if(view==='clients'){ 
    try{ 
      if(!D.clients.length) D.clients=await api('/api/clients');
      if(!D.projects.length) D.projects=await api('/api/projects');
      if(!D.invoices.length) D.invoices=await api('/api/invoices');
    }catch(_){} 
  }
  if(view==='projects' && !D.projects.length){ try{ D.projects=await api('/api/projects'); D.clients=await api('/api/clients'); }catch(_){} }
  if(view==='quotations' && !D.quotes.length){ try{ D.quotes=await api('/api/quotations'); D.projects=await api('/api/projects'); }catch(_){} }
  if(view==='invoices' && !D.invoices.length){ try{ D.invoices=await api('/api/invoices'); D.projects=await api('/api/projects'); }catch(_){} }
  if(view==='treasury' && !D.treasury.length){ try{ D.treasury=await api('/api/treasury'); }catch(_){} }
  if(view==='catalog' && !D.catalog.length){ try{ D.catalog=await api('/api/catalog'); }catch(_){} }
  if(view==='memos' && !D.memos.length){ try{ D.memos=await api('/api/memos'); }catch(_){} }
  if(view==='clients') renderClients();
  if(view==='projects') renderProjects();
  if(view==='quotations') renderQuotes();
  if(view==='invoices') renderInvoices();
  if(view==='treasury') renderTreasury();
  if(view==='catalog') renderCatalog();
  if(view==='memos') renderMemos();
}

/* ============================ Dashboard ============================ */
async function loadDashboard(){
  $('#stats').innerHTML=''; $('#dashLoading').style.display='block';
  try{
    const s=await api('/api/dashboard/stats');
    $('#dashLoading').style.display='none';
    const balClass = s.treasuryBalance>=0?'pos':'neg';
    $('#stats').innerHTML=`
      ${stat('👤',s.clients,'عملاء')}
      ${stat('📁',s.projects,'مشاريع')}
      ${stat('📝',s.quotations,'عروض أسعار')}
      ${stat('🧾',s.invoices,'فواتير',money(s.invoicesTotal))}
      ${stat('✅','','مدفوع',money(s.invoicesPaid),'pos')}
      ${stat('⏳','','مستحق',money(Math.max(0,(s.invoicesTotal||0)-(s.invoicesPaid||0))),'neg')}
      ${stat('💰',s.treasuryBalance>=0?money(s.treasuryBalance):money(s.treasuryBalance),'رصيد الخزينة','','',balClass)}
      ${stat('📦',s.catalog,'مادة في الكتالوج')}
      ${stat('🗒️',s.memos,'مذكرات')}`;
  }catch(e){ $('#dashLoading').innerHTML='تعذر تحميل الإحصائيات'; }
}
function stat(ico,val,lbl,sub,cls){ return `<div class="stat ${cls||''}">
    <span class="ico">${ico}</span><div class="lbl">${lbl}</div>
    <div class="val">${val}</div>${sub?`<div class="muted" style="font-size:12px;margin-top:4px">${sub}</div>`:''}</div>`; }

/* ============================ Client name lookup ============================ */
function clientName(id){ const c=D.clients.find(x=>x.id===id); return c?c.name:'—'; }
function projectName(id){ const p=D.projects.find(x=>x.id===id); return p?p.name:'—'; }

/* ============================ RENDER: Clients ============================ */
function renderClients(){
  const q=($('#searchClients').value||'').toLowerCase();
  const debtFilter=$('#filterClientsDebt').value;
  
  const clientsData = D.clients.map(c => {
    const cInvs = D.invoices.filter(i => i.client_id === c.id);
    const totalInv = cInvs.reduce((s,i) => s+num(i.totalAmount), 0);
    const totalPaid = cInvs.reduce((s,i) => s+num(i.paidAmount), 0);
    const debt = totalInv - totalPaid;
    return {...c, debt, projectsCount: D.projects.filter(p => p.client_id === c.id).length};
  });

  const rows=clientsData.filter(c=> {
    if(debtFilter === 'debt' && c.debt <= 0) return false;
    if(debtFilter === 'no_debt' && c.debt > 0) return false;
    if(q && !((c.name||'').toLowerCase().includes(q) || (c.phone||'').toLowerCase().includes(q) || (c.company||'').toLowerCase().includes(q))) return false;
    return true;
  });
  
  const t=$('#tblClients');
  if(!clientsData.length) return emptyTable(t,6,'لا يوجد عملاء بعد');
  if(!rows.length) return emptyTable(t,6,'لا يوجد عملاء يطابقون شروط البحث');
  
  t.innerHTML=`<thead><tr><th>الاسم</th><th>الشركة / الهاتف</th><th>المشاريع</th><th>المتبقي (الديون)</th><th>تاريخ الإضافة</th><th></th></tr></thead>
    <tbody>${rows.map(c=>`<tr style="cursor:pointer" onclick="openClientDetails('${esc(c.id)}')">
      <td><b style="color:var(--accent);font-size:15px">${esc(c.name)}</b></td>
      <td><div style="font-weight:700">${esc(c.company)||'—'}</div><div class="muted" style="font-size:12px;margin-top:3px">${esc(c.phone)||'—'}</div></td>
      <td><span class="pill" style="background:var(--bg)">${c.projectsCount} مشروع</span></td>
      <td><b style="color:${c.debt>0?'var(--red)':'var(--green)'}; font-size:16px">${money(c.debt)}</b></td>
      <td><div class="muted" style="font-size:13px">${shortDate(c.created_at)}</div></td>
      <td class="row-actions" onclick="event.stopPropagation()">
        <button class="btn ghost sm" onclick="editClient('${esc(c.id)}')">تعديل</button>
        <button class="btn danger sm" onclick="delItem('clients','${esc(c.id)}')">حذف</button>
      </td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ MODAL: Client Details ============================ */
function openClientDetails(id){
  const c = D.clients.find(x=>x.id===id);
  if(!c) return;
  const cProjs = D.projects.filter(p=>p.client_id===id);
  const cInvs = D.invoices.filter(i=>i.client_id===id);
  const totalInv = cInvs.reduce((s,i) => s+num(i.totalAmount), 0);
  const totalPaid = cInvs.reduce((s,i) => s+num(i.paidAmount), 0);
  const debt = totalInv - totalPaid;
  
  openModal(`ملف العميل: ${esc(c.name)}`, `
    <div class="stats" style="grid-template-columns:1fr 1fr 1fr; margin-bottom:20px; gap:12px">
      ${stat('📁',cProjs.length,'المشاريع','','pos')}
      ${stat('🧾',money(totalInv),'إجمالي الفواتير')}
      ${stat('💰',money(debt),'المتبقي (الديون)','',debt>0?'neg':'pos')}
    </div>
    <div class="grid2">
      <div>
        <h3 style="margin-bottom:12px; font-size:16px; color:var(--text)">مشاريع العميل</h3>
        <div class="table-wrap" style="max-height:220px; margin-bottom:20px; border-radius:14px; border:1px solid var(--border); overflow:hidden">
          <table style="font-size:13px">
            <thead style="box-shadow:none"><tr><th>المشروع</th><th>الحالة</th><th>التاريخ</th></tr></thead>
            <tbody>
              ${cProjs.length ? cProjs.map(p=>`<tr><td><b>${esc(p.name)}</b></td><td><span class="pill ${esc(p.status||'')}">${esc(p.status||'—')}</span></td><td>${shortDate(p.created_at)}</td></tr>`).join('') : `<tr><td colspan="3" class="muted" style="text-align:center; padding:20px">لا يوجد مشاريع</td></tr>`}
            </tbody>
          </table>
        </div>
      </div>
      <div>
        <h3 style="margin-bottom:12px; font-size:16px; color:var(--text)">فواتير العميل</h3>
        <div class="table-wrap" style="max-height:220px; margin-bottom:20px; border-radius:14px; border:1px solid var(--border); overflow:hidden">
          <table style="font-size:13px">
            <thead style="box-shadow:none"><tr><th>الإجمالي</th><th>المدفوع</th><th>المتبقي</th></tr></thead>
            <tbody>
              ${cInvs.length ? cInvs.map(i=>`<tr><td>${money(i.totalAmount)}</td><td><span style="color:var(--green)">${money(i.paidAmount)}</span></td><td><b style="color:${(num(i.totalAmount)-num(i.paidAmount))>0?'var(--red)':'var(--green)'}">${money(num(i.totalAmount)-num(i.paidAmount))}</b></td></tr>`).join('') : `<tr><td colspan="3" class="muted" style="text-align:center; padding:20px">لا يوجد فواتير</td></tr>`}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  `, `<button class="btn ghost" onclick="closeModal()">إغلاق</button>`, true);
}

/* ============================ RENDER: Projects ============================ */
function renderProjects(){
  const q=($('#searchProjects').value||'').toLowerCase();
  const rows=D.projects.filter(p=> !q || (p.name||'').toLowerCase().includes(q) || clientName(p.client_id).toLowerCase().includes(q));
  const t=$('#tblProjects');
  if(!D.projects.length) return emptyTable(t,5,'لا توجد مشاريع بعد');
  t.innerHTML=`<thead><tr><th>المشروع</th><th>العميل</th><th>الحالة</th><th>تاريخ الإنشاء</th><th></th></tr></thead>
    <tbody>${rows.map(p=>`<tr style="cursor:pointer" onclick="openProjectWorkspace('${esc(p.id)}')">
      <td><b>${esc(p.name)}</b>${p.notes?`<div class="muted" style="font-size:12px">${esc(p.notes)}</div>`:''}</td>
      <td>${esc(clientName(p.client_id))}</td>
      <td><span class="pill ${esc(p.status||'lead')}">${esc(p.status||'lead')}</span></td>
      <td>${shortDate(p.created_at)}</td>
      <td class="row-actions" onclick="event.stopPropagation()"><button class="btn danger sm" onclick="delItem('projects','${esc(p.id)}')">حذف</button></td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ WORKSPACE: Projects ============================ */
let currentWsProject = null;
let wsData = { funds:[], purchases:[], expenses:[], docs:[] };

async function openProjectWorkspace(id){
  const p = D.projects.find(x=>x.id===id);
  if(!p) return;
  currentWsProject = p;
  
  showView('project-workspace');
  $('#pageTitle').innerHTML = `مساحة عمل المشروع: ${esc(p.name)}`;
  $('#pageSub').innerHTML = `العميل: ${esc(clientName(p.client_id))} · الحالة: ${esc(p.status)}`;
  
  const tabs = [
    {id:'overview', lbl:'نظرة عامة'},
    {id:'timeline', lbl:'الجدول الزمني'},
    {id:'finance', lbl:'التمويل'},
    {id:'purchases', lbl:'المشتريات'},
    {id:'expenses', lbl:'المصاريف'},
    {id:'quotes', lbl:'العروض'},
    {id:'invoices', lbl:'الفواتير'},
    {id:'docs', lbl:'الوثائق'}
  ];
  $('#wsTabs').innerHTML = tabs.map(t=>`<div class="ws-tab" id="tab-${t.id}" onclick="switchWsTab('${t.id}')">${t.lbl}</div>`).join('');
  
  // Load initial data
  $('#wsContent').innerHTML = '<div class="loading-cell"><span class="spinner"></span> جارٍ التحميل...</div>';
  
  try {
    const [f, pur, exp, d] = await Promise.all([
      api(`/api/projects/${id}/funds`).catch(()=>[]),
      api(`/api/projects/${id}/purchases`).catch(()=>[]),
      api(`/api/projects/${id}/expenses`).catch(()=>[]),
      api(`/api/projects/${id}/documents`).catch(()=>[])
    ]);
    wsData.funds = f || [];
    wsData.purchases = pur || [];
    wsData.expenses = exp || [];
    wsData.docs = d || [];
  } catch(e) {
    console.error('Failed to load project data', e);
  }
  
  switchWsTab('overview');
}

function switchWsTab(tab){
  $$('.ws-tab').forEach(el=>el.classList.remove('active'));
  const activeTab = $(`#tab-${tab}`);
  if(activeTab) activeTab.classList.add('active');
  const c = $('#wsContent');
  if(tab==='overview') renderWsOverview(c);
  else if(tab==='timeline') renderWsTimeline(c);
  else if(tab==='finance') renderWsFinance(c);
  else if(tab==='purchases') renderWsPurchases(c);
  else if(tab==='expenses') renderWsExpenses(c);
  else if(tab==='quotes') renderWsQuotes(c);
  else if(tab==='invoices') renderWsInvoices(c);
  else if(tab==='docs') renderWsDocs(c);
  else c.innerHTML = '<div class="empty"><div class="big">🚧</div><div>سيتم إضافة هذا القسم في المراحل القادمة</div></div>';
}

function renderWsOverview(c){
  const p = currentWsProject;
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>تفاصيل المشروع</h2></div>
    <div style="padding:20px; font-size:14px; line-height:1.6">
      <div style="margin-bottom:12px"><b>اسم المشروع:</b> ${esc(p.name)}</div>
      <div style="margin-bottom:12px"><b>العميل:</b> ${esc(clientName(p.client_id))}</div>
      <div style="margin-bottom:12px"><b>تاريخ الإنشاء:</b> ${shortDate(p.created_at)}</div>
      <div style="margin-bottom:12px"><b>ملاحظات:</b> ${esc(p.notes||'لا توجد ملاحظات')}</div>
    </div></div>
  `;
}

function renderWsTimeline(c){
  const p = currentWsProject;
  
  let content = '';
  if(!p.timeline_start_date && !p.timeline_end_date) {
    content = `<div class="empty" style="padding:40px; text-align:center;">
      <div class="big" style="font-size:48px; margin-bottom:16px;">⏳</div>
      <div style="font-size:16px; font-weight:bold; color:var(--text); margin-bottom:8px;">الجدول الزمني غير محدد</div>
      <div style="color:var(--muted); font-size:14px; margin-bottom:24px;">لم يتم تعيين تواريخ البدء والانتهاء لهذا المشروع بعد.</div>
      <button class="btn" onclick="openTimelineEditor()">إعداد الجدول الزمني</button>
    </div>`;
  } else {
    // Calculate progress
    const start = new Date(p.timeline_start_date);
    const end = p.timeline_end_date ? new Date(p.timeline_end_date) : null;
    const now = new Date();
    
    let totalDays = 0, passedDays = 0, progress = 0;
    let daysLeft = '—';
      if(start && end && !isNaN(start.getTime()) && !isNaN(end.getTime())) {
        if(p.timeline_type === 'مرحلي') {
          let curr = new Date(start);
          while(curr <= end) {
            const day = curr.getDay(); 
            if(day !== 5 && day !== 6) totalDays++;
            curr.setDate(curr.getDate() + 1);
          }
          curr = new Date(start);
          while(curr <= now && curr <= end) {
            const day = curr.getDay();
            if(day !== 5 && day !== 6) passedDays++;
            curr.setDate(curr.getDate() + 1);
          }
        } else {
          totalDays = Math.max(1, (end - start) / (1000 * 60 * 60 * 24));
          passedDays = Math.max(0, (now - start) / (1000 * 60 * 60 * 24));
        }
        
        progress = Math.min(100, Math.max(0, (passedDays / Math.max(1, totalDays)) * 100));
        
        if(p.timeline_type === 'مرحلي') {
          let left = 0, late = 0;
          if (now < end) {
             let curr = new Date(now);
             while(curr <= end) {
               const day = curr.getDay();
               if(day !== 5 && day !== 6) left++;
               curr.setDate(curr.getDate() + 1);
             }
             daysLeft = left > 0 ? left + ' يوم عمل متبقي' : 'ينتهي اليوم';
          } else {
             let curr = new Date(end);
             while(curr <= now) {
               const day = curr.getDay();
               if(day !== 5 && day !== 6) late++;
               curr.setDate(curr.getDate() + 1);
             }
             daysLeft = late > 0 ? 'متأخر ' + late + ' يوم عمل' : 'ينتهي اليوم';
          }
        } else {
          const left = Math.ceil((end - now) / (1000 * 60 * 60 * 24));
          if(left > 0) daysLeft = left + ' يوم متبقي';
          else if(left < 0) daysLeft = 'متأخر ' + Math.abs(left) + ' يوم';
          else daysLeft = 'ينتهي اليوم';
        }
      }
    
    content = `
      <div style="padding:24px;">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:24px;">
          <div>
            <div style="font-size:14px; color:var(--muted); margin-bottom:4px;">حالة الجدول</div>
            <div style="font-size:18px; font-weight:bold; color:var(--text);">${daysLeft}</div>
          </div>
          <button class="btn ghost" onclick="openTimelineEditor()">تعديل الجدول</button>
        </div>
        
        <div style="background:rgba(0,0,0,0.06); height:12px; border-radius:6px; margin-bottom:12px; overflow:hidden;">
          <div style="background:var(--accent); height:100%; width:${progress}%; transition:width 1s ease-out;"></div>
        </div>
        <div style="display:flex; justify-content:space-between; font-size:13px; color:var(--muted);">
          <div>البدء: <b style="color:var(--text)">${shortDate(p.timeline_start_date)}</b></div>
          <div>النسبة: <b style="color:var(--text)">${progress.toFixed(0)}%</b></div>
          <div>الانتهاء: <b style="color:var(--text)">${shortDate(p.timeline_end_date)}</b></div>
        </div>
        
        <div style="margin-top:32px; border-top:1px solid var(--border); padding-top:24px; display:grid; grid-template-columns:1fr 1fr; gap:16px;">
          <div class="stat">
            <span class="ico">📅</span><div class="lbl">نوع الجدول</div>
            <div class="val" style="font-size:16px">${esc(p.timeline_type||'غير محدد')}</div>
          </div>
          <div class="stat">
            <span class="ico">⏱️</span><div class="lbl">إجمالي الأيام</div>
            <div class="val" style="font-size:16px">${totalDays > 0 ? Math.ceil(totalDays) + ' يوم' : '—'}</div>
          </div>
        </div>
      </div>
    `;
  }
  
  c.innerHTML = `
    <div class="card">
      <div class="card-h"><h2>متابعة الجدول الزمني</h2></div>
      ${content}
    </div>
  `;
}

function openTimelineEditor(){
  const p = currentWsProject;
  const rawStart = p.timeline_start_date ? p.timeline_start_date.substring(0,10) : '';
  const rawEnd = p.timeline_end_date ? p.timeline_end_date.substring(0,10) : '';
  
  openModal('إعداد الجدول الزمني', `
    <div class="field">
      <label>تاريخ البدء</label>
      <input type="date" id="tlStart" value="${rawStart}">
    </div>
    <div class="field">
      <label>تاريخ الانتهاء المتوقع</label>
      <input type="date" id="tlEnd" value="${rawEnd}">
    </div>
    <div class="field">
      <label>نوع الجدول (مرحلي، متصل، مرن...)</label>
      <select id="tlType">
        <option value="متصل" ${p.timeline_type==='متصل'?'selected':''}>متصل (يشمل جميع الأيام)</option>
        <option value="مرحلي" ${p.timeline_type==='مرحلي'?'selected':''}>مرحلي (يستثني إجازات نهاية الأسبوع)</option>
        <option value="مرن" ${p.timeline_type==='مرن'?'selected':''}>مرن</option>
      </select>
    </div>
  `, foot('حفظ التغييرات', 'saveTimeline()'));
}

async function saveTimeline(){
  const start = $('#tlStart').value;
  const end = $('#tlEnd').value;
  const type = $('#tlType').value;
  
  try {
    closeModal();
    const body = {
      timeline_start_date: start ? new Date(start).toISOString() : null,
      timeline_end_date: end ? new Date(end).toISOString() : null,
      timeline_type: type
    };
    await api(`/api/projects/${currentWsProject.id}/timeline`, {
      method: 'PUT',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify(body)
    });
    toast('تم تحديث الجدول الزمني بنجاح', 'ok');
    
    // Refresh project data locally
    D.projects = await api('/api/projects');
    currentWsProject = D.projects.find(x=>x.id===currentWsProject.id);
    renderWsTimeline($('#wsContent'));
    // Also refresh the projects table in background
    renderProjects();
  } catch(e) {
    toast('فشل التحديث: ' + e.message, 'err');
  }
}

function renderWsFinance(c){
  const funds = wsData.funds;
  
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>دفعات التمويل</h2>
      <button class="btn sm" onclick="openFundEditor()">إضافة تمويل</button>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>المبلغ</th><th>النوع</th><th>المصدر/الجهة</th><th>التاريخ</th></tr></thead>
      <tbody>
        ${funds.length ? funds.map(f=>`<tr>
          <td><b style="color:var(--green)">${money(f.amount)}</b></td>
          <td><span class="pill">${esc(f.fund_type)}</span></td>
          <td>${esc(f.source||'')} ${f.lender_name?`(${esc(f.lender_name)})`:''}</td>
          <td>${shortDate(f.created_at)}</td>
        </tr>`).join('') : `<tr><td colspan="4" class="muted" style="text-align:center; padding:20px">لا توجد دفعات تمويل مسجلة لهذا المشروع</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function renderWsPurchases(c){
  const items = wsData.purchases;
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>مشتريات المشروع ومواد الموردين</h2>
      <div>
        <button class="btn sm ghost" onclick="openImportQuotes()">استيراد من عرض سعر</button>
        <button class="btn sm" onclick="openPurchaseEditor()">إضافة مشتريات</button>
      </div>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>المادة/الصنف</th><th>الكمية</th><th>السعر</th><th>الإجمالي</th><th>المورد</th><th>التاريخ</th></tr></thead>
      <tbody>
        ${items.length ? items.map(i=>`<tr>
          <td><b>${esc(i.item_name)}</b></td>
          <td>${num(i.quantity)}</td>
          <td>${money(i.unit_price)}</td>
          <td><b style="color:var(--accent)">${money(num(i.quantity)*num(i.unit_price))}</b></td>
          <td>${esc(i.supplier_name||'')}</td>
          <td>${shortDate(i.created_at)}</td>
        </tr>`).join('') : `<tr><td colspan="6" class="muted" style="text-align:center; padding:20px">لا توجد مشتريات مسجلة</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function renderWsExpenses(c){
  const exps = wsData.expenses;
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>المصاريف التشغيلية والإدارية</h2>
      <button class="btn sm" onclick="openExpenseEditor()">إضافة مصاريف</button>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>الوصف</th><th>الفئة</th><th>المبلغ</th><th>المستفيد</th><th>التاريخ</th></tr></thead>
      <tbody>
        ${exps.length ? exps.map(e=>`<tr>
          <td><b>${esc(e.description)}</b></td>
          <td><span class="pill">${esc(e.category)}</span></td>
          <td><b style="color:var(--red)">${money(e.amount)}</b></td>
          <td>${esc(e.beneficiary||'')}</td>
          <td>${shortDate(e.created_at)}</td>
        </tr>`).join('') : `<tr><td colspan="5" class="muted" style="text-align:center; padding:20px">لا توجد مصاريف مسجلة</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function openFundEditor(){
  openModal('إضافة دفعة تمويل', `
    <div class="field"><label>المبلغ</label><input type="number" id="fAmount" min="0" step="0.01"></div>
    <div class="field"><label>نوع التمويل</label>
      <select id="fType"><option value="سلفة">سلفة / قرض</option><option value="دفعة مقدمة">دفعة مقدمة (مستخلص)</option><option value="تمويل ذاتي">تمويل ذاتي</option></select>
    </div>
    <div class="field"><label>جهة التمويل / المقرض</label><input type="text" id="fLender" placeholder="اسم الجهة أو الشخص"></div>
  `, foot('حفظ التمويل', 'saveFund()'));
}
async function saveFund(){
  const amount = $('#fAmount').value;
  if(!amount) return toast('المبلغ مطلوب', 'err');
  try{
    closeModal();
    await postJSON(`/api/projects/${currentWsProject.id}/funds`, {
      amount: amount, fund_type: $('#fType').value, lender_name: $('#fLender').value
    });
    toast('تمت الإضافة بنجاح', 'ok');
    wsData.funds = await api(`/api/projects/${currentWsProject.id}/funds`);
    renderWsFinance($('#wsContent'));
  }catch(e){ toast(e.message, 'err'); }
}

function openPurchaseEditor(){
  openModal('إضافة مشتريات للمشروع', `
    <div class="field"><label>اسم المادة / الصنف</label><input type="text" id="pName"></div>
    <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px;">
      <div class="field"><label>الكمية</label><input type="number" id="pQty" value="1" min="1" step="0.01"></div>
      <div class="field"><label>سعر الوحدة</label><input type="number" id="pPrice" min="0" step="0.01"></div>
    </div>
    <div class="field"><label>المورد (اختياري)</label><input type="text" id="pSupplier"></div>
  `, foot('حفظ المشتريات', 'savePurchase()'));
}
async function savePurchase(){
  const item_name = $('#pName').value, quantity = $('#pQty').value, unit_price = $('#pPrice').value;
  if(!item_name || !quantity || !unit_price) return toast('الاسم والكمية والسعر مطلوبين', 'err');
  try{
    closeModal();
    await postJSON(`/api/projects/${currentWsProject.id}/purchases`, {
      item_name, quantity, unit_price, supplier_name: $('#pSupplier').value
    });
    toast('تمت الإضافة بنجاح', 'ok');
    wsData.purchases = await api(`/api/projects/${currentWsProject.id}/purchases`);
    renderWsPurchases($('#wsContent'));
  }catch(e){ toast(e.message, 'err'); }
}

function openExpenseEditor(){
  openModal('إضافة مصاريف للمشروع', `
    <div class="field"><label>وصف المصروف</label><input type="text" id="exDesc"></div>
    <div class="field"><label>المبلغ</label><input type="number" id="exAmount" min="0" step="0.01"></div>
    <div class="field"><label>الفئة</label>
      <select id="exCat"><option value="نقل ومواصلات">نقل ومواصلات</option><option value="أجور عمال">أجور عمال</option><option value="إكراميات وضيافة">إكراميات وضيافة</option><option value="رسوم حكومية">رسوم حكومية</option><option value="أخرى">أخرى</option></select>
    </div>
  `, foot('حفظ المنصرف', 'saveExpense()'));
}
async function saveExpense(){
  const desc = $('#exDesc').value, amount = $('#exAmount').value;
  if(!desc || !amount) return toast('الوصف والمبلغ مطلوبين', 'err');
  try{
    closeModal();
    await postJSON(`/api/projects/${currentWsProject.id}/expenses`, {
      description: desc, amount: amount, category: $('#exCat').value
    });
    toast('تمت الإضافة بنجاح', 'ok');
    wsData.expenses = await api(`/api/projects/${currentWsProject.id}/expenses`);
    renderWsExpenses($('#wsContent'));
  }catch(e){ toast(e.message, 'err'); }
}

async function openImportQuotes(){
  if(!D.quotes.length){ try{ D.quotes=await api('/api/quotations'); }catch(_){} }
  const projectQuotes = D.quotes.filter(q => q.project_id === currentWsProject.id);
  if(!projectQuotes.length) {
    return toast('لا توجد عروض أسعار لهذا المشروع', 'err');
  }
  
  openModal('استيراد مواد من عرض سعر', `
    <div class="field"><label>اختر عرض السعر</label>
      <select id="importQuoteId">
        ${projectQuotes.map(q => `<option value="${q.id}">عرض سعر #${q.id.substring(0,6)} - الإجمالي: ${money(q.calculatedTotal||q.total_amount)}</option>`).join('')}
      </select>
    </div>
    <div style="font-size:13px; color:var(--muted); margin-top:8px;">سيتم جلب جميع المواد المدرجة في العرض وإضافتها كمشتريات للمشروع تلقائياً.</div>
  `, foot('بدء الاستيراد', 'importQuotesSubmit()'));
}

async function importQuotesSubmit(){
  const qId = $('#importQuoteId').value;
  if(!qId) return;
  try{
    closeModal();
    toast('جاري الاستيراد...', 'ok');
    await postJSON(`/api/projects/${currentWsProject.id}/purchases/import_quote`, { quote_id: qId });
    toast('تم استيراد المواد بنجاح ✓', 'ok');
    wsData.purchases = await api(`/api/projects/${currentWsProject.id}/purchases`);
    renderWsPurchases($('#wsContent'));
  }catch(e){ toast(e.message, 'err'); }
}

let currentDocItems = [];
let currentDocTotals = { discount: 0, subtotal: 0, total: 0, tax: 0, notes: '' };

function openCreateQuotation(){
  currentDocItems = [];
  updateDocTotals('quote');
  
  openModal('إنشاء عرض سعر', `
    <div style="display:flex; gap:20px; flex-wrap:wrap">
      <!-- Left side: Items -->
      <div style="flex:2; min-width:300px">
        <h4 style="margin-top:0">البنود</h4>
        <div id="docItemsList" style="max-height:300px; overflow-y:auto; border:1px solid var(--border); border-radius:8px; padding:8px; margin-bottom:12px; background:rgba(0,0,0,0.02)">
        </div>
        <div style="display:grid; grid-template-columns:2fr 1fr 1.5fr 1fr 1.5fr auto; gap:8px; align-items:end; margin-bottom:12px">
          <div class="field" style="margin:0"><label>اسم البند</label><input type="text" id="dqName"></div>
          <div class="field" style="margin:0"><label>الكمية</label><input type="number" id="dqQty" value="1" min="1"></div>
          <div class="field" style="margin:0"><label>التكلفة</label><input type="number" id="dqCost" min="0" oninput="calcDqPrice()"></div>
          <div class="field" style="margin:0"><label>الهامش%</label><input type="number" id="dqMargin" min="0" oninput="calcDqPrice()"></div>
          <div class="field" style="margin:0"><label>سعر البيع</label><input type="number" id="dqPrice" min="0" oninput="calcDqMargin()"></div>
          <button class="btn primary" style="height:38px; padding:0 16px; margin-bottom:0" onclick="addDocItem('quote')">إضافة</button>
        </div>
      </div>
      
      <!-- Right side: Summary -->
      <div style="flex:1; min-width:250px; background:var(--bg); padding:20px; border-radius:12px; border:1px solid var(--border); box-shadow:var(--out-shadow-sm)">
        <h4 style="margin-top:0">الملخص</h4>
        <div class="field"><label>قيمة الخصم العام</label><input type="number" id="docDiscount" value="0" min="0" oninput="updateDocTotals('quote')"></div>
        <div class="field"><label>الملاحظات والشروط</label><textarea id="docNotes" rows="4"></textarea></div>
        
        <div style="margin-top:20px; padding-top:16px; border-top:1px solid var(--border)">
          <div style="display:flex; justify-content:space-between; margin-bottom:8px"><span>المجموع:</span> <b id="lblSubtotal">0.00</b></div>
          <div style="display:flex; justify-content:space-between; margin-bottom:8px; color:var(--red)"><span>الخصم:</span> <b id="lblDiscount">0.00</b></div>
          <div style="display:flex; justify-content:space-between; margin-top:12px; padding-top:12px; border-top:2px dashed var(--border); font-size:20px; color:var(--accent)">
            <b>الإجمالي النهائي:</b> <b id="lblTotal">0.00</b>
          </div>
        </div>
      </div>
    </div>
  `, foot('حفظ وإصدار', 'saveQuotation()'), true);
  
  renderDocItems('quote');
}

function calcDqPrice(){
  const cost = parseFloat($('#dqCost').value)||0;
  const margin = parseFloat($('#dqMargin').value)||0;
  if(cost > 0) {
    $('#dqPrice').value = (cost + (cost * margin / 100)).toFixed(2);
  }
}
function calcDqMargin(){
  const cost = parseFloat($('#dqCost').value)||0;
  const price = parseFloat($('#dqPrice').value)||0;
  if(cost > 0 && price > 0) {
    $('#dqMargin').value = (((price - cost) / cost) * 100).toFixed(2);
  }
}

function openCreateInvoice(){
  currentDocItems = [];
  updateDocTotals('invoice');
  
  openModal('إنشاء فاتورة', `
    <div style="display:flex; gap:20px; flex-wrap:wrap">
      <div style="flex:2; min-width:300px">
        <h4 style="margin-top:0">البنود</h4>
        <div id="docItemsList" style="max-height:300px; overflow-y:auto; border:1px solid var(--border); border-radius:8px; padding:8px; margin-bottom:12px; background:rgba(0,0,0,0.02)"></div>
        <div style="display:grid; grid-template-columns:3fr 1fr 2fr auto; gap:8px; align-items:end; margin-bottom:12px">
          <div class="field" style="margin:0"><label>اسم البند</label><input type="text" id="dqName"></div>
          <div class="field" style="margin:0"><label>الكمية</label><input type="number" id="dqQty" value="1" min="1"></div>
          <div class="field" style="margin:0"><label>سعر الوحدة</label><input type="number" id="dqPrice" min="0"></div>
          <button class="btn primary" style="height:38px; padding:0 16px; margin-bottom:0" onclick="addDocItem('invoice')">إضافة</button>
        </div>
      </div>
      
      <div style="flex:1; min-width:250px; background:var(--bg); padding:20px; border-radius:12px; border:1px solid var(--border); box-shadow:var(--out-shadow-sm)">
        <h4 style="margin-top:0">الملخص</h4>
        <div style="display:flex; gap:12px">
          <div class="field" style="flex:1"><label>الخصم</label><input type="number" id="docDiscount" value="0" min="0" oninput="updateDocTotals('invoice')"></div>
          <div class="field" style="flex:1"><label>الضريبة %</label><input type="number" id="docTax" value="15" min="0" oninput="updateDocTotals('invoice')"></div>
        </div>
        
        <div style="margin-top:20px; padding-top:16px; border-top:1px solid var(--border)">
          <div style="display:flex; justify-content:space-between; margin-bottom:8px"><span>المجموع:</span> <b id="lblSubtotal">0.00</b></div>
          <div style="display:flex; justify-content:space-between; margin-bottom:8px; color:var(--red)"><span>الخصم:</span> <b id="lblDiscount">0.00</b></div>
          <div style="display:flex; justify-content:space-between; margin-bottom:8px; color:var(--orange)"><span>الضريبة:</span> <b id="lblTax">0.00</b></div>
          <div style="display:flex; justify-content:space-between; margin-top:12px; padding-top:12px; border-top:2px dashed var(--border); font-size:20px; color:var(--accent)">
            <b>الإجمالي النهائي:</b> <b id="lblTotal">0.00</b>
          </div>
        </div>
      </div>
    </div>
  `, foot('حفظ وإصدار', 'saveInvoice()'), true);
  
  renderDocItems('invoice');
}

function addDocItem(type){
  const name = $('#dqName').value.trim();
  const qty = parseFloat($('#dqQty').value)||1;
  const price = parseFloat($('#dqPrice').value)||0;
  
  if(!name || price <= 0) return toast('أدخل اسم البند والسعر بشكل صحيح', 'err');
  
  let item = { name, custom_name: name, qty, unit_price: price };
  if(type === 'quote'){
    item.unit_cost = parseFloat($('#dqCost').value)||0;
    item.markup_percent = parseFloat($('#dqMargin').value)||0;
  }
  
  currentDocItems.push(item);
  
  $('#dqName').value = '';
  $('#dqQty').value = '1';
  $('#dqPrice').value = '';
  if(type === 'quote'){
    $('#dqCost').value = '';
    $('#dqMargin').value = '';
  }
  
  renderDocItems(type);
  $('#dqName').focus();
}

function removeDocItem(idx, type){
  currentDocItems.splice(idx, 1);
  renderDocItems(type);
}

function renderDocItems(type){
  const list = $('#docItemsList');
  if(!currentDocItems.length){
    list.innerHTML = '<div style="text-align:center; padding:30px; color:var(--muted); font-size:14px">لم يتم إضافة بنود بعد</div>';
  } else {
    list.innerHTML = currentDocItems.map((it, i) => `
      <div style="display:flex; justify-content:space-between; padding:12px; border-bottom:1px solid var(--border); background:#fff; border-radius:8px; margin-bottom:6px; box-shadow:0 1px 2px rgba(0,0,0,0.02)">
        <div style="flex:1">
          <div style="font-weight:bold; font-size:14px; margin-bottom:4px">${esc(it.name)}</div>
          <div style="font-size:12px; color:var(--muted)">
            الكمية: ${it.qty} × ${money(it.unit_price)}
            ${type==='quote' ? (it.unit_cost||it.markup_percent ? ` | التكلفة: ${money(it.unit_cost)} | الهامش: ${it.markup_percent}%` : '') : ''}
          </div>
        </div>
        <div style="font-weight:bold; font-size:16px; color:var(--accent); display:flex; align-items:center; gap:16px">
          ${money(it.qty * it.unit_price)}
          <button onclick="removeDocItem(${i}, '${type}')" style="background:none; border:none; color:var(--red); cursor:pointer; font-size:18px; padding:4px; margin-top:-4px">✖</button>
        </div>
      </div>
    `).join('');
  }
  updateDocTotals(type);
}

function updateDocTotals(type){
  const sub = currentDocItems.reduce((acc, it) => acc + (it.qty * it.unit_price), 0);
  const disc = parseFloat($('#docDiscount') ? $('#docDiscount').value : 0) || 0;
  
  let afterDisc = sub - disc;
  if(afterDisc < 0) afterDisc = 0;
  
  let taxAmt = 0;
  if(type === 'invoice') {
    const tax = parseFloat($('#docTax') ? $('#docTax').value : 0) || 0;
    taxAmt = afterDisc * (tax / 100);
  }
  
  const total = afterDisc + taxAmt;
  
  if($('#lblSubtotal')) $('#lblSubtotal').textContent = money(sub);
  if($('#lblDiscount')) $('#lblDiscount').textContent = money(disc);
  if($('#lblTax')) $('#lblTax').textContent = money(taxAmt);
  if($('#lblTotal')) $('#lblTotal').textContent = money(total);
  
  currentDocTotals = { subtotal: sub, discount: disc, tax: taxAmt, total: total };
}

async function saveQuotation(){
  if(!currentDocItems.length) return toast('أضف بنداً واحداً على الأقل', 'err');
  const disc = parseFloat($('#docDiscount').value) || 0;
  const notes = $('#docNotes').value.trim();
  
  try {
    const btn = event.target;
    btn.disabled = true;
    toast('جاري حفظ العرض...', 'ok');
    
    const payloadItems = currentDocItems.map(it => ({
      name: it.name,
      qty: it.qty,
      unit_cost: it.unit_cost,
      unit_price: it.unit_price
    }));
    
    await postJSON('/api/quotations', {
      project_id: currentWsProject.id,
      discount: disc,
      status: 'draft',
      notes: notes,
      items: payloadItems,
      total_amount: currentDocTotals.total
    });
    
    closeModal();
    toast('تم إنشاء العرض بنجاح ✓', 'ok');
    D.quotes = await api('/api/quotations');
    renderWsQuotes($('#wsContent'));
  } catch(e) { 
    toast(e.message, 'err'); 
    event.target.disabled = false;
  }
}

async function saveInvoice(){
  if(!currentDocItems.length) return toast('أضف بنداً واحداً على الأقل', 'err');
  const disc = parseFloat($('#docDiscount').value) || 0;
  
  try {
    const btn = event.target;
    btn.disabled = true;
    toast('جاري حفظ الفاتورة...', 'ok');
    
    const payloadItems = currentDocItems.map(it => ({
      name: it.name,
      qty: it.qty,
      unit_cost: it.unit_price, 
      unit_price: it.unit_price
    }));
    
    await postJSON('/api/invoices', {
      project_id: currentWsProject.id,
      discount: disc,
      items: payloadItems,
      total_amount: currentDocTotals.total
    });
    
    closeModal();
    toast('تم إنشاء الفاتورة بنجاح ✓', 'ok');
    D.invoices = await api('/api/invoices');
    renderWsInvoices($('#wsContent'));
  } catch(e) { 
    toast(e.message, 'err'); 
    event.target.disabled = false;
  }
}

function renderWsQuotes(c){
  const quotes = D.quotes.filter(x=> x.project_id === currentWsProject.id);
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>عروض الأسعار المرتبطة بالمشروع</h2>
      <button class="btn sm" onclick="openCreateQuotation()">إنشاء عرض</button>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>الإجمالي</th><th>الخصم</th><th>الحالة</th><th>التاريخ</th></tr></thead>
      <tbody>
        ${quotes.length ? quotes.map(q=>`<tr>
          <td><b>${money(q.total_amount || q.calculatedTotal)}</b></td>
          <td>${money(q.discount)}</td>
          <td><span class="pill ${esc(q.status||'draft')}">${esc(q.status||'draft')}</span></td>
          <td>${shortDate(q.created_at)}</td>
        </tr>`).join('') : `<tr><td colspan="4" class="muted" style="text-align:center; padding:20px">لا توجد عروض أسعار مسجلة</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function renderWsInvoices(c){
  const invs = D.invoices.filter(x=> x.project_id === currentWsProject.id);
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>فواتير المشروع والمستخلصات</h2>
      <button class="btn sm" onclick="openCreateInvoice()">إنشاء فاتورة</button>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>الإجمالي</th><th>المدفوع</th><th>المتبقي</th><th>تاريخ الإصدار</th><th>تاريخ الاستحقاق</th></tr></thead>
      <tbody>
        ${invs.length ? invs.map(i=>`<tr>
          <td><b>${money(i.total_amount)}</b></td>
          <td><span style="color:var(--green)">${money(i.paid_amount)}</span></td>
          <td><b style="color:${(num(i.total_amount)-num(i.paid_amount))>0?'var(--red)':'var(--green)'}">${money(num(i.total_amount)-num(i.paid_amount))}</b></td>
          <td>${shortDate(i.issue_date)}</td>
          <td>${shortDate(i.due_date)}</td>
        </tr>`).join('') : `<tr><td colspan="5" class="muted" style="text-align:center; padding:20px">لا توجد فواتير مسجلة</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function renderWsDocs(c){
  const docs = wsData.docs;
  c.innerHTML = `
    <div class="card"><div class="card-h"><h2>مستندات ووثائق المشروع</h2>
      <button class="btn sm" onclick="openCreateDocument()">إضافة مستند</button>
    </div>
    <div class="table-wrap"><table style="font-size:13px">
      <thead><tr><th>عنوان المستند</th><th>نوع المستند</th><th>موجه إلى</th><th>تاريخ المستند</th><th>الإجراءات</th></tr></thead>
      <tbody>
        ${docs.length ? docs.map(d=>`<tr>
          <td><b style="color:var(--accent)">${esc(d.title)}</b></td>
          <td>${esc(d.document_type === 'contract' ? 'عقد' : (d.document_type === 'letter' ? 'خطاب/رسالة' : 'عام'))}</td>
          <td>${esc(d.addressed_to||'—')}</td>
          <td>${shortDate(d.document_date)}</td>
          <td class="row-actions">
            <button class="btn danger sm" onclick="deleteDocument('${esc(d.id)}')">حذف</button>
          </td>
        </tr>`).join('') : `<tr><td colspan="5" class="muted" style="text-align:center; padding:20px">لا توجد مستندات مسجلة</td></tr>`}
      </tbody>
    </table></div></div>
  `;
}

function openCreateDocument(){
  openModal('إضافة مستند جديد', `
    <div class="field"><label>عنوان المستند <span class="req">*</span></label><input type="text" id="docTitle" placeholder="مثال: عقد تأسيس, خطاب تعميد..."></div>
    <div class="grid2">
      <div class="field"><label>نوع المستند</label>
        <select id="docType">
          <option value="general">عام</option>
          <option value="contract">عقد</option>
          <option value="letter">خطاب/رسالة</option>
        </select>
      </div>
      <div class="field"><label>تاريخ المستند</label><input type="date" id="docDate" value="${new Date().toISOString().split('T')[0]}"></div>
    </div>
    <div class="field"><label>موجه إلى (اختياري)</label><input type="text" id="docAddressedTo" placeholder="اسم الجهة أو الشخص المستلم"></div>
    <div class="field"><label>محتوى المستند أو تفاصيل إضافية</label><textarea id="docContent" rows="4"></textarea></div>
  `, foot('حفظ المستند', 'saveDocument()'));
}

async function saveDocument(){
  const title = $('#docTitle').value.trim();
  if(!title) return toast('عنوان المستند مطلوب', 'err');
  
  try {
    const btn = event.target;
    btn.disabled = true;
    toast('جاري حفظ المستند...', 'ok');
    
    await postJSON('/api/projects/'+currentWsProject.id+'/documents', {
      title: title,
      document_type: $('#docType').value,
      document_date: $('#docDate').value,
      addressed_to: $('#docAddressedTo').value.trim(),
      content: $('#docContent').value.trim()
    });
    
    closeModal();
    toast('تم حفظ المستند بنجاح ✓', 'ok');
    
    wsData.docs = await api('/api/projects/'+currentWsProject.id+'/documents');
    renderWsDocs($('#wsContent'));
  } catch(e) { 
    toast(e.message, 'err'); 
    event.target.disabled = false;
  }
}

async function deleteDocument(docId){
  if(!confirm('هل أنت متأكد من حذف هذا المستند؟')) return;
  try {
    await api('/api/projects/'+currentWsProject.id+'/documents/'+docId, { method: 'DELETE' });
    toast('تم الحذف بنجاح', 'ok');
    wsData.docs = await api('/api/projects/'+currentWsProject.id+'/documents');
    renderWsDocs($('#wsContent'));
  } catch(e) {
    toast(e.message, 'err');
  }
}

/* ============================ RENDER: Quotations ============================ */
function renderQuotes(){
  const q=($('#searchQuotes').value||'').toLowerCase();
  const rows=D.quotes.filter(x=> !q || projectName(x.project_id).toLowerCase().includes(q) || (x.status||'').toLowerCase().includes(q));
  const t=$('#tblQuotes');
  if(!D.quotes.length) return emptyTable(t,5,'لا توجد عروض أسعار بعد');
  t.innerHTML=`<thead><tr><th>المشروع</th><th>الإجمالي</th><th>الخصم</th><th>الحالة</th><th>التاريخ</th><th></th></tr></thead>
    <tbody>${rows.map(x=>`<tr>
      <td>${esc(projectName(x.project_id))}</td>
      <td><b>${money(x.calculated_total)}</b></td>
      <td>${money(x.discount)}</td>
      <td><span class="pill ${esc(x.status||'draft')}">${esc(x.status||'draft')}</span></td>
      <td>${shortDate(x.created_at)}</td>
      <td class="row-actions"><button class="btn danger sm" onclick="delItem('quotations','${esc(x.id)}')">حذف</button></td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ RENDER: Invoices ============================ */
function renderInvoices(){
  const q=($('#searchInvoices').value||'').toLowerCase();
  const rows=D.invoices.filter(x=> !q || projectName(x.project_id).toLowerCase().includes(q) || (x.status||'').toLowerCase().includes(q));
  const t=$('#tblInvoices');
  if(!D.invoices.length) return emptyTable(t,6,'لا توجد فواتير بعد');
  t.innerHTML=`<thead><tr><th>المشروع</th><th>الإجمالي</th><th>المدفوع</th><th>المتبقي</th><th>الحالة</th><th>الاستحقاق</th><th></th></tr></thead>
    <tbody>${rows.map(x=>{ const rem=Math.max(0,num(x.total_amount)-num(x.paid_amount));
      return `<tr>
        <td>${esc(projectName(x.project_id))}</td>
        <td><b>${money(x.total_amount)}</b></td>
        <td>${money(x.paid_amount)}</td>
        <td>${money(rem)}</td>
        <td><span class="pill ${esc(x.status||'unpaid')}">${esc(x.status||'unpaid')}</span></td>
        <td>${shortDate(x.due_date)}</td>
        <td class="row-actions">
          <button class="btn ghost sm" onclick="openPayment('${esc(x.id)}')">دفعة</button>
          <button class="btn danger sm" onclick="delItem('invoices','${esc(x.id)}')">حذف</button>
        </td>
      </tr>`; }).join('')}</tbody>`;
}

/* ============================ RENDER: Treasury ============================ */
function renderTreasury(){
  const dep=D.treasury.filter(t=>t.type==='deposit').reduce((s,t)=>s+num(t.amount),0);
  const wit=D.treasury.filter(t=>t.type==='withdrawal').reduce((s,t)=>s+num(t.amount),0);
  $('#treasuryStats').innerHTML=`${stat('⬇️',money(dep),'إجمالي الإيداعات','','pos')}
    ${stat('⬆️',money(wit),'إجمالي المصروفات','','neg')}
    ${stat('💰',money(dep-wit),'الرصيد الحالي','',(dep-wit)>=0?'pos':'neg')}`;
  const q=($('#searchTreasury').value||'').toLowerCase();
  const rows=D.treasury.filter(t=> !q || (t.description||'').toLowerCase().includes(q) || (t.type||'').toLowerCase().includes(q));
  const t=$('#tblTreasury');
  if(!D.treasury.length) return emptyTable(t,4,'لا توجد حركات في الخزينة');
  t.innerHTML=`<thead><tr><th>النوع</th><th>المبلغ</th><th>الوصف</th><th>التاريخ</th></tr></thead>
    <tbody>${rows.map(tr=>`<tr>
      <td><span class="pill ${esc(tr.type)}">${tr.type==='deposit'?'إيداع':'سحب'}</span></td>
      <td class="${tr.type==='deposit'?'':'muted'}" style="color:${tr.type==='deposit'?'#66bb6a':'#ef5350'};font-weight:700">${tr.type==='deposit'?'+':'-'} ${money(tr.amount)}</td>
      <td>${esc(tr.description)||'—'}</td>
      <td>${shortDate(tr.transaction_date)}</td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ RENDER: Catalog ============================ */
function renderCatalog(){
  const q=($('#searchCatalog').value||'').toLowerCase();
  const rows=D.catalog.filter(c=> !q || (c.name||'').toLowerCase().includes(q) || (c.category||'').toLowerCase().includes(q));
  const t=$('#tblCatalog');
  if(!D.catalog.length) return emptyTable(t,5,'لا توجد مواد في الكتالوج');
  t.innerHTML=`<thead><tr><th>المادة</th><th>الفئة</th><th>الوحدة</th><th>السعر</th><th>تحديث</th><th></th></tr></thead>
    <tbody>${rows.map(c=>`<tr>
      <td><b>${esc(c.name)}</b>${c.description?`<div class="muted" style="font-size:12px">${esc(c.description)}</div>`:''}</td>
      <td>${esc(c.category)||'—'}</td><td>${esc(c.unit)||'—'}</td>
      <td><b>${money(c.current_price)}</b></td>
      <td>${shortDate(c.updated_at)}</td>
      <td class="row-actions"><button class="btn danger sm" onclick="delItem('catalog','${esc(c.id)}')">حذف</button></td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ RENDER: Memos ============================ */
function renderMemos(){
  const q=($('#searchMemos').value||'').toLowerCase();
  const rows=D.memos.filter(m=> !q || (m.title||'').toLowerCase().includes(q) || (m.to_name||'').toLowerCase().includes(q));
  const t=$('#tblMemos');
  if(!D.memos.length) return emptyTable(t,4,'لا توجد مذكرات');
  t.innerHTML=`<thead><tr><th>العنوان</th><th>إلى</th><th>المحتوى</th><th>التاريخ</th><th></th></tr></thead>
    <tbody>${rows.map(m=>`<tr>
      <td><b>${esc(m.title)}</b></td>
      <td>${esc(m.to_name)||'—'}</td>
      <td style="max-width:340px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(m.content)||'—'}</td>
      <td>${shortDate(m.date||m.created_at)}</td>
      <td class="row-actions"><button class="btn danger sm" onclick="delItem('memos','${esc(m.id)}')">حذف</button></td>
    </tr>`).join('')}</tbody>`;
}

/* ============================ Modal core ============================ */
function openModal(title, bodyHtml, footHtml, wide){
  $('#modalTitle').textContent=title;
  $('#modalBody').innerHTML=bodyHtml;
  $('#modalFoot').innerHTML=footHtml;
  $('#modal').classList.toggle('wide', !!wide);
  $('#overlay').classList.add('show');
}
function closeModal(){ $('#overlay').classList.remove('show'); }
function foot(submitLabel, onclick, extra){ return `${extra||''}<button class="btn ghost" onclick="closeModal()">إلغاء</button><button class="btn primary" onclick="${onclick}">${submitLabel}</button>`; }
function fillProjects(selectId){ const el=$('#'+selectId); if(!el) return;
  el.innerHTML='<option value="">— اختر المشروع —</option>'+D.projects.map(p=>`<option value="${esc(p.id)}">${esc(p.name)} (${esc(clientName(p.client_id))})</option>`).join('');
}
function fillClients(selectId){ const el=$('#'+selectId); if(!el) return;
  el.innerHTML='<option value="">— اختر العميل —</option>'+D.clients.map(c=>`<option value="${esc(c.id)}">${esc(c.name)}</option>`).join('');
}

/* ============================ MODAL: Client ============================ */
function openClient(){
  openModal('إضافة عميل جديد',`
    <div class="field"><label>اسم العميل <span class="req">*</span></label><input id="f_name" placeholder="الاسم الكامل"></div>
    <div class="grid2">
      <div class="field"><label>رقم الهاتف</label><input id="f_phone" placeholder="رقم الجوال"></div>
      <div class="field"><label>اسم الشركة</label><input id="f_company" placeholder="الشركة"></div>
    </div>`,
    foot('حفظ العميل','submitClient()'));
  setTimeout(()=>$('#f_name').focus(),50);
}
async function submitClient(){
  const name=$('#f_name').value.trim();
  if(!name){ toast('الاسم مطلوب','err'); return; }
  try{ await postJSON('/api/clients',{name,phone:$('#f_phone').value,company_name:$('#f_company').value});
    D.clients=await api('/api/clients'); closeModal(); renderClients(); loadDashboard(); toast('تم حفظ العميل ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

function editClient(id){
  const c = D.clients.find(x=>x.id===id);
  if(!c) return;
  openModal('تعديل بيانات العميل',`
    <input type="hidden" id="e_client_id" value="${esc(c.id)}">
    <div class="field"><label>اسم العميل <span class="req">*</span></label><input id="e_name" value="${esc(c.name)}"></div>
    <div class="grid2">
      <div class="field"><label>رقم الهاتف</label><input id="e_phone" value="${esc(c.phone||'')}"></div>
      <div class="field"><label>اسم الشركة</label><input id="e_company" value="${esc(c.company||'')}"></div>
    </div>`,
    foot('حفظ التعديلات','submitEditClient()'));
}
async function submitEditClient(){
  const id=$('#e_client_id').value;
  const name=$('#e_name').value.trim();
  if(!name){ toast('الاسم مطلوب','err'); return; }
  try{ 
    await api('/api/clients/'+id,{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify({name,phone:$('#e_phone').value,company_name:$('#e_company').value})});
    D.clients=await api('/api/clients'); closeModal(); renderClients(); toast('تم التعديل بنجاح ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Project ============================ */
async function openProject(){
  if(!D.clients.length){ try{ D.clients=await api('/api/clients'); }catch(_){} }
  openModal('إضافة مشروع جديد',`
    <div class="field"><label>العميل <span class="req">*</span></label><select id="p_client"></select></div>
    <div class="field"><label>اسم المشروع <span class="req">*</span></label><input id="p_name" placeholder="عنوان المشروع"></div>
    <div class="field"><label>ملاحظات</label><textarea id="p_notes" placeholder="تفاصiل إضافية"></textarea></div>`,
    foot('حفظ المشروع','submitProject()'));
  fillClients('p_client');
}
async function submitProject(){
  const client_id=$('#p_client').value, name=$('#p_name').value.trim();
  if(!client_id){ toast('اختر العميل','err'); return; }
  if(!name){ toast('اسم المشروع مطلوب','err'); return; }
  try{ await postJSON('/api/projects',{client_id,name,notes:$('#p_notes').value});
    D.projects=await api('/api/projects'); closeModal(); renderProjects(); loadDashboard(); toast('تم حفظ المشروع ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Treasury ============================ */
let _trType='deposit';
function openTreasury(){
  _trType='deposit';
  openModal('إضافة حركة خزينة',`
    <div class="field"><label>نوع الحركة</label>
      <div class="seg" id="tr_seg">
        <button type="button" class="on" onclick="setTrType('deposit')">إيداع ⬇️</button>
        <button type="button" onclick="setTrType('withdrawal')">سحب ⬆️</button>
      </div></div>
    <div class="field"><label>المبلغ <span class="req">*</span></label><input id="tr_amount" type="number" min="0" step="0.01" placeholder="0.00"></div>
    <div class="field"><label>الوصف</label><input id="tr_desc" placeholder="بيان الحركة"></div>`,
    foot('حفظ الحركة','submitTreasury()'));
}
function setTrType(t){ _trType=t;
  $$('#tr_seg button').forEach((b,i)=> b.classList.toggle('on', (i===0&&t==='deposit')||(i===1&&t==='withdrawal')) ); }
async function submitTreasury(){
  const amount=num($('#tr_amount').value);
  if(amount<=0){ toast('أدخل مبلغاً صحيحاً','err'); return; }
  try{ await postJSON('/api/treasury',{type:_trType,amount,description:$('#tr_desc').value});
    D.treasury=await api('/api/treasury'); closeModal(); renderTreasury(); loadDashboard(); toast('تم حفظ الحركة ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Catalog ============================ */
function openCatalog(){
  openModal('إضافة مادة للكتالوج',`
    <div class="grid2">
      <div class="field"><label>اسم المادة <span class="req">*</span></label><input id="c_name"></div>
      <div class="field"><label>الفئة</label><input id="c_cat" placeholder="مثال: كهرباء"></div>
    </div>
    <div class="grid2">
      <div class="field"><label>الوحدة <span class="req">*</span></label><input id="c_unit" placeholder="قطعة / متر / كرتون"></div>
      <div class="field"><label>السعر</label><input id="c_price" type="number" min="0" step="0.01" value="0"></div>
    </div>
    <div class="field"><label>الوصف</label><textarea id="c_desc"></textarea></div>`,
    foot('حفظ المادة','submitCatalog()'));
}
async function submitCatalog(){
  const name=$('#c_name').value.trim(), unit=$('#c_unit').value.trim();
  if(!name){ toast('اسم المادة مطلوب','err'); return; }
  if(!unit){ toast('الوحدة مطلوبة','err'); return; }
  try{ await postJSON('/api/catalog',{name,category:$('#c_cat').value,unit,
        description:$('#c_desc').value,current_price:num($('#c_price').value)});
    D.catalog=await api('/api/catalog'); closeModal(); renderCatalog(); loadDashboard(); toast('تم حفظ المادة ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Memo ============================ */
function openMemo(){
  openModal('إضافة مذكرة',`
    <div class="grid2">
      <div class="field"><label>العنوان <span class="req">*</span></label><input id="m_title"></div>
      <div class="field"><label>إلى</label><input id="m_to" placeholder="الجهة / الاسم"></div>
    </div>
    <div class="field"><label>المحتوى <span class="req">*</span></label><textarea id="m_content" style="min-height:110px"></textarea></div>
    <div class="field"><label>التاريخ</label><input id="m_date" type="date"></div>`,
    foot('حفظ المذكرة','submitMemo()'));
}
async function submitMemo(){
  const title=$('#m_title').value.trim(), content=$('#m_content').value.trim();
  if(!title){ toast('العنوان مطلوب','err'); return; }
  if(!content){ toast('المحتوى مطلوب','err'); return; }
  try{ await postJSON('/api/memos',{title,to_name:$('#m_to').value,content,
        date:$('#m_date').value||new Date().toISOString().slice(0,10)});
    D.memos=await api('/api/memos'); closeModal(); renderMemos(); loadDashboard(); toast('تم حفظ المذكرة ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ LINE ITEMS (quote/invoice) ============================ */
function itemRow(){ const d=document.createElement('div'); d.className='item-row';
  d.innerHTML=`<input placeholder="اسم البند" class="it_name">
    <input type="number" class="it_qty" min="0" step="0.01" value="1" placeholder="الكمية" oninput="recalc()">
    <input type="number" class="it_cost" min="0" step="0.01" value="0" placeholder="التكلفة" oninput="recalc()">
    <input type="number" class="it_price" min="0" step="0.01" value="0" placeholder="سعر البيع" oninput="recalc()">
    <button type="button" class="item-x" onclick="this.parentNode.remove();recalc()">×</button>`;
  return d;
}
function gatherItems(){ return $$('.item-row').map(r=>({
  name:$('.it_name',r).value.trim(),
  qty:num($('.it_qty',r).value),
  unit_cost:num($('.it_cost',r).value),
  unit_price:num($('.it_price',r).value)
})).filter(i=>i.name||i.qty||i.unit_price); }
function recalc(){ const items=gatherItems();
  const sub=items.reduce((s,i)=>s+i.qty*i.unit_price,0);
  const disc=num($('#i_disc')?$('#i_disc').value:0);
  const tot=Math.max(0,sub-disc);
  if($('#subVal')) $('#subVal').textContent=money(sub);
  if($('#totVal')) $('#totVal').textContent=money(tot);
}

/* ============================ MODAL: Quotation ============================ */
async function openQuote(){
  if(!D.projects.length){ try{ D.projects=await api('/api/projects'); }catch(_){} }
  openModal('عرض سعر جديد',`
    <div class="grid2">
      <div class="field"><label>المشروع <span class="req">*</span></label><select id="q_proj"></select></div>
      <div class="field"><label>الخصم</label><input id="i_disc" type="number" min="0" step="0.01" value="0" oninput="recalc()"></div>
    </div>
    <div class="field"><label>الحالة</label><select id="q_status">
      <option value="draft">draft</option><option value="sent">sent</option>
      <option value="accepted">accepted</option><option value="rejected">rejected</option></select></div>
    <div class="field"><label>بنود العرض</label>
      <div class="items" id="itemsBox"></div>
      <button class="btn ghost sm" type="button" onclick="$('#itemsBox').appendChild(itemRow());recalc()">+ إضافة بند</button>
    </div>
    <div class="total-line"><span>المجموع الفرعي</span><b id="subVal">0.00</b></div>
    <div class="total-line grand"><span>الإجمالي</span><b id="totVal">0.00</b></div>
    <div class="field" style="margin-top:12px"><label>ملاحظات</label><textarea id="q_notes"></textarea></div>`,
    foot('حفظ العرض','submitQuote()'), true);
  fillProjects('q_proj');
  $('#itemsBox').appendChild(itemRow());
  recalc();
}
async function submitQuote(){
  const project_id=$('#q_proj').value;
  if(!project_id){ toast('اختر المشروع','err'); return; }
  const items=gatherItems();
  const discount=num($('#i_disc').value);
  const total=Math.max(0, items.reduce((s,i)=>s+i.qty*i.unit_price,0) - discount);
  try{ await postJSON('/api/quotations',{project_id,discount,status:$('#q_status').value,
        notes:$('#q_notes').value,items,total_amount:total});
    D.quotes=await api('/api/quotations'); closeModal(); renderQuotes(); loadDashboard(); toast('تم حفظ عرض السعر ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Invoice ============================ */
async function openInvoice(){
  if(!D.projects.length){ try{ D.projects=await api('/api/projects'); }catch(_){} }
  openModal('فاتورة جديدة',`
    <div class="grid2">
      <div class="field"><label>المشروع <span class="req">*</span></label><select id="iv_proj"></select></div>
      <div class="field"><label>تاريخ الاستحقاق</label><input id="iv_due" type="date"></div>
    </div>
    <div class="field"><label>بنود الفاتورة</label>
      <div class="items" id="itemsBox"></div>
      <button class="btn ghost sm" type="button" onclick="$('#itemsBox').appendChild(itemRow());recalc()">+ إضافة بند</button>
    </div>
    <div class="total-line"><span>المجموع الفرعي</span><b id="subVal">0.00</b></div>
    <div class="total-line grand"><span>الإجمالي</span><b id="totVal">0.00</b></div>
    <div class="field" style="margin-top:12px"><label>ملاحظات</label><textarea id="iv_notes"></textarea></div>`,
    foot('حفظ الفاتورة','submitInvoice()'), true);
  fillProjects('iv_proj');
  $('#itemsBox').appendChild(itemRow());
  recalc();
}
async function submitInvoice(){
  const project_id=$('#iv_proj').value;
  if(!project_id){ toast('اختر المشروع','err'); return; }
  const items=gatherItems();
  if(!items.length){ toast('أضف بنداً واحداً على الأقل','err'); return; }
  const total=items.reduce((s,i)=>s+i.qty*i.unit_price,0);
  try{ await postJSON('/api/invoices',{project_id,due_date:$('#iv_due').value,items,
        total_amount:total,notes:$('#iv_notes').value});
    D.invoices=await api('/api/invoices'); closeModal(); renderInvoices(); loadDashboard(); toast('تم حفظ الفاتورة ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ MODAL: Payment ============================ */
function openPayment(invoiceId){
  openModal('تسجيل دفعة',`
    <div class="field"><label>المبلغ <span class="req">*</span></label><input id="pay_amount" type="number" min="0" step="0.01"></div>
    <div class="field"><label>طريقة الدفع <span class="req">*</span></label><select id="pay_method">
      <option value="cash">نقداً</option><option value="transfer">تحويل</option>
      <option value="card">بطاقة</option><option value="cheque">شيك</option></select></div>
    <div class="grid2">
      <div class="field"><label>رقم العملية</label><input id="pay_txn"></div>
      <div class="field"><label>ملاحظات</label><input id="pay_notes"></div>
    </div>`,
    foot('تسجيل الدفعة','submitPayment(\''+invoiceId+'\')'));
  setTimeout(()=>$('#pay_amount').focus(),50);
}
async function submitPayment(invoiceId){
  const amount=num($('#pay_amount').value);
  if(amount<=0){ toast('أدخل مبلغاً صحيحاً','err'); return; }
  try{ await postJSON('/api/invoices/'+invoiceId+'/payments',{amount,payment_method:$('#pay_method').value,
        transaction_id:$('#pay_txn').value,notes:$('#pay_notes').value});
    D.invoices=await api('/api/invoices'); closeModal(); renderInvoices(); renderTreasury(); loadDashboard(); toast('تم تسجيل الدفعة ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ Delete ============================ */
async function delItem(section, id){
  if(!confirm('هل أنت متأكد من الحذف؟ لا يمكن التراجع.')) return;
  try{ await del('/api/'+section+'/'+id);
    const map={clients:'clients',projects:'projects',quotations:'quotes',invoices:'invoices',catalog:'catalog',memos:'memos'};
    D[map[section]]=await api('/api/'+section);
    ({clients:renderClients,projects:renderProjects,quotations:renderQuotes,invoices:renderInvoices,catalog:renderCatalog,memos:renderMemos})[section]();
    loadDashboard();
    toast('تم الحذف ✓','ok');
  }catch(e){ toast(e.message,'err'); }
}

/* ============================ Init & Theme ============================ */
function toggleTheme() {
  const current = document.documentElement.getAttribute('data-theme');
  const next = current === 'dark' ? 'light' : 'dark';
  document.documentElement.setAttribute('data-theme', next);
  localStorage.setItem('theme', next);
}
const savedTheme = localStorage.getItem('theme') || 'light';
if(savedTheme === 'dark') document.documentElement.setAttribute('data-theme', 'dark');

showView('dashboard');
</script>
</body>
</html>
''';
