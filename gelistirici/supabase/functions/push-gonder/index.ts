// Supabase Edge Function: push-gonder
// Veritabanı her dakika (kuyrukta bildirim varsa) bu fonksiyonu çağırır.
// Gerekli gizli değerler (Supabase → Edge Functions → Secrets):
//   PUSH_GIZLI           : (isteğe bağlı) oyun.ayarlar.push_gizli ile aynı metin. Yoksa anahtar veritabanından
//                          public.push_gizli_dogru ile doğrulanır (02.12.2026'dan beri canlıda böyle).
//   FCM_SERVICE_ACCOUNT  : Firebase servis hesabı JSON dosyasının tamamı
// SUPABASE_URL ve SUPABASE_SERVICE_ROLE_KEY Supabase tarafından otomatik verilir.
import { calistir, dogrula } from "./cekirdek.mjs";

async function yetkili(gizli) {
  if (!gizli || gizli.length < 32) return false;
  const ortam = Deno.env.get("PUSH_GIZLI");
  if (ortam) return gizli === ortam;
  const r = await fetch(`${Deno.env.get("SUPABASE_URL")}/rest/v1/rpc/push_gizli_dogru`, {
    method: "POST",
    headers: { "Content-Type": "application/json", apikey: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"), Authorization: `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")}` },
    body: JSON.stringify({ p_gizli: gizli })
  });
  return r.ok && (await r.json()) === true;
}

Deno.serve(async (req) => {
  if (!(await yetkili(req.headers.get("x-gizli")))) {
    return new Response("yetkisiz", { status: 401 });
  }
  try {
    let govde = {};
    try { govde = await req.json(); } catch (_) { govde = {}; }
    if (govde && govde.dogrula) {
      const d = await dogrula({ hesap: JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") || "{}"), fetch });
      return new Response(JSON.stringify(d), { headers: { "Content-Type": "application/json" } });
    }
    const sonuc = await calistir({
      supabaseUrl: Deno.env.get("SUPABASE_URL"),
      servisAnahtari: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),
      hesap: JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") || "{}"),
      fetch
    });
    return new Response(JSON.stringify(sonuc), { headers: { "Content-Type": "application/json" } });
  } catch (err) {
    return new Response(JSON.stringify({ hata: String(err && err.message || err) }), { status: 500, headers: { "Content-Type": "application/json" } });
  }
});
