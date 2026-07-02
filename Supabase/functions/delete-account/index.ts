// delete-account — permanently deletes the CALLING user's account.
//
// Required because the client can't delete auth.users, and storage.objects
// can't be cleared via SQL (protect_delete) yet blocks the auth delete via FK.
// Order: storage objects -> public rows (children first) -> auth user.
//
// Deploy (dashboard editor or CLI):
//   supabase functions deploy delete-account --project-ref <ref>
// Uses the built-in SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY secrets.

import { createClient } from "npm:@supabase/supabase-js@2";

Deno.serve(async (req) => {
  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    const jwt = authHeader.replace("Bearer ", "");
    if (!jwt) return json({ ok: false, error: "missing token" }, 401);

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Resolve the caller from their JWT — the function only ever deletes SELF.
    const { data: userData, error: userError } = await admin.auth.getUser(jwt);
    if (userError || !userData?.user) {
      return json({ ok: false, error: "invalid token" }, 401);
    }
    const uid = userData.user.id;

    // 1. Storage: empty the user's folders in both buckets.
    for (const bucket of ["avatars", "session-photos"]) {
      const { data: files } = await admin.storage.from(bucket).list(uid, { limit: 1000 });
      if (files?.length) {
        await admin.storage.from(bucket).remove(files.map((f) => `${uid}/${f.name}`));
      }
    }

    // 2. Public rows, children first (robust even without ON DELETE CASCADE).
    const { data: sessions } = await admin.from("sessions").select("id").eq("user_id", uid);
    const sessionIds = (sessions ?? []).map((s) => s.id);
    if (sessionIds.length) {
      await admin.from("session_sets").delete().in("session_id", sessionIds);
      await admin.from("session_comments").delete().in("session_id", sessionIds);
      await admin.from("session_likes").delete().in("session_id", sessionIds);
    }
    await admin.from("session_comments").delete().eq("user_id", uid);
    await admin.from("session_likes").delete().eq("user_id", uid);

    const { data: templates } = await admin.from("workout_templates").select("id").eq("user_id", uid);
    const templateIds = (templates ?? []).map((t) => t.id);
    if (templateIds.length) {
      await admin.from("template_exercises").delete().in("template_id", templateIds);
    }

    await admin.from("sessions").delete().eq("user_id", uid);
    await admin.from("workout_templates").delete().eq("user_id", uid);
    await admin.from("custom_exercises").delete().eq("user_id", uid);
    await admin.from("friendships").delete().or(`requester_id.eq.${uid},addressee_id.eq.${uid}`);
    await admin.from("user_blocks").delete().or(`blocker_id.eq.${uid},blocked_id.eq.${uid}`);
    await admin.from("content_reports").delete().eq("reporter_id", uid);
    await admin.from("profiles").delete().eq("id", uid);

    // 3. The auth user itself.
    const { error: deleteError } = await admin.auth.admin.deleteUser(uid);
    if (deleteError) return json({ ok: false, error: deleteError.message }, 500);

    return json({ ok: true });
  } catch (e) {
    return json({ ok: false, error: `${e}` }, 500);
  }
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
