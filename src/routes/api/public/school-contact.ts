import { createFileRoute } from "@tanstack/react-router";

// نقطة عامة للقراءة فقط: بيانات التواصل العامة للمدرسة لتطبيق أولياء الأمور.
// لا تُرجع أي بيانات طلاب أو أولياء أمور أو مفاتيح. القراءة بمفتاح الخادم داخل المعالج فقط.
export const Route = createFileRoute("/api/public/school-contact")({
  server: {
    handlers: {
      GET: async () => {
        const headers = { "Cache-Control": "public, max-age=300" };
        try {
          const { supabaseAdmin } = await import("@/integrations/supabase/client.server");
          const { data, error } = await supabaseAdmin
            .from("schools")
            .select("name, whatsapp_number")
            .eq("is_active", true)
            .order("created_at", { ascending: true })
            .limit(1)
            .maybeSingle();
          if (error || !data) return Response.json({ name: "", whatsapp_number: "", facebook_url: "" }, { status: 200, headers });
          const digits = /^[0-9]{8,15}$/.test(data.whatsapp_number ?? "") ? (data.whatsapp_number as string) : "";
          return Response.json({ name: data.name ?? "", whatsapp_number: digits, facebook_url: "" }, { status: 200, headers });
        } catch {
          return Response.json({ name: "", whatsapp_number: "", facebook_url: "" }, { status: 200, headers });
        }
      },
    },
  },
});
